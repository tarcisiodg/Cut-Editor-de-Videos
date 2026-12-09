import 'dart:convert';
import 'dart:io';
import '../models/editor_models.dart';

bool get isSupportedPlatform =>
    Platform.isWindows || Platform.isLinux || Platform.isMacOS;

int _even(double n) {
  final r = n.round();
  return r.isEven ? r : r + 1;
}

({int width, int height}) _resolveDimensions(
  AspectRatioPreset ratio,
  String resolution,
) {
  final h = resolution == '4k'
      ? 2160
      : resolution == '720p'
          ? 720
          : 1080;
  switch (ratio) {
    case AspectRatioPreset.portrait9x16:
      return (width: _even(h.toDouble()), height: _even(h * 16 / 9));
    case AspectRatioPreset.square1x1:
      return (width: _even(h.toDouble()), height: _even(h.toDouble()));
    case AspectRatioPreset.landscape16x9:
      return (width: _even(h * 16 / 9), height: _even(h.toDouble()));
  }
}

String _hexToFfmpeg(String hex, {double alpha = 1.0}) {
  final clean = hex.replaceAll('#', '').trim();
  final rgb = clean.length == 8
      ? clean.substring(2, 8)
      : clean.length == 6
          ? clean
          : 'FFFFFF';
  return '0x$rgb@${alpha.clamp(0.0, 1.0).toStringAsFixed(2)}';
}

Future<String?> findFfmpegBinary() async {
  if (!isSupportedPlatform) return null;
  final sep = Platform.pathSeparator;
  final exeDir = File(Platform.resolvedExecutable).parent.path;
  final exeName = Platform.isWindows ? 'ffmpeg.exe' : 'ffmpeg';

  final candidates = [
    '$exeDir${sep}bin$sep$exeName',
    '$exeDir$sep$exeName',
    '${Directory.current.path}${sep}server${sep}node_modules${sep}ffmpeg-static$sep$exeName',
    '${Directory.current.path}$sep..${sep}server${sep}node_modules${sep}ffmpeg-static$sep$exeName',
  ];

  for (final path in candidates) {
    if (await File(path).exists()) return path;
  }

  try {
    final check = await Process.run(
      Platform.isWindows ? 'where' : 'which',
      [exeName],
    );
    if (check.exitCode == 0) {
      final found = (check.stdout as String).trim().split(RegExp(r'\r?\n')).first;
      if (found.isNotEmpty) return found;
    }
  } catch (_) {}

  return null;
}

Future<String> renderLocally({
  required VideoProject project,
  required ExportSettings settings,
  void Function(int progress)? onProgress,
}) async {
  final ffmpeg = await findFfmpegBinary();
  if (ffmpeg == null) {
    throw Exception(
      'ffmpeg.exe não encontrado. Coloque ffmpeg.exe em bin\\ ou use o Servidor Remoto.',
    );
  }

  final dims = _resolveDimensions(project.aspectRatio, settings.resolution);
  final totalDuration = project.totalDuration.clamp(1.0, 3600.0);
  final fps = settings.fps;
  final format = settings.format == 'webm' ? 'webm' : 'mp4';

  final inputs = <String>[];
  final filters = <String>[
    'color=c=black:s=${dims.width}x${dims.height}:d=${totalDuration.toStringAsFixed(3)}:r=$fps,format=rgba[base0]',
  ];

  String currentVideo = 'base0';
  int stage = 1;

  for (final track in project.tracks.where(
    (t) => !t.isHidden && (t.type == TrackType.video || t.type == TrackType.image),
  )) {
    for (final clip in track.clips) {
      final start = clip.startTime.clamp(0.0, 3600.0);
      final dur = clip.duration.clamp(0.1, 3600.0);
      final end = start + dur;
      final label = 'v_$stage';
      final chain = <String>[];

      if (clip.localPath != null &&
          clip.localPath!.isNotEmpty &&
          await File(clip.localPath!).exists()) {
        final idx = inputs.length ~/ 2;
        inputs.addAll(['-i', clip.localPath!]);
        chain.add(
          '[$idx:v]trim=start=${clip.trimStart.toStringAsFixed(3)}:duration=${(dur * clip.speed).toStringAsFixed(3)},setpts=(PTS-STARTPTS)/${clip.speed.toStringAsFixed(4)},fps=$fps',
        );
      } else {
        final color = _hexToFfmpeg(clip.demoColor).split('@').first;
        chain.add(
          'color=c=$color:s=${dims.width}x${dims.height}:d=${dur.toStringAsFixed(3)}:r=$fps',
        );
      }

      if (clip.chromaKeyEnabled) {
        final keyColor = _hexToFfmpeg(clip.chromaKeyColor).split('@').first;
        chain.add(
          'chromakey=$keyColor:${clip.chromaKeySimilarity.toStringAsFixed(2)}:${clip.chromaKeyBlend.toStringAsFixed(2)}',
        );
      }

      chain.addAll([
        'scale=${dims.width}:${dims.height}:force_original_aspect_ratio=decrease',
        'pad=${dims.width}:${dims.height}:(ow-iw)/2:(oh-ih)/2:black',
        'format=rgba',
        'setpts=PTS+${start.toStringAsFixed(3)}/TB',
      ]);

      filters.add('${chain.join(',')}[$label]');
      final next = 'base$stage';
      filters.add(
        '[$currentVideo][$label]overlay=0:0:enable=\'between(t,${start.toStringAsFixed(3)},${end.toStringAsFixed(3)})\':eof_action=pass[$next]',
      );
      currentVideo = next;
      stage++;
    }
  }

  filters.add('[$currentVideo]format=yuv420p[vout]');
  filters.add('anullsrc=r=44100:cl=stereo,atrim=0:${totalDuration.toStringAsFixed(3)}[aout]');

  final sep = Platform.pathSeparator;
  final userProfile = Platform.environment['USERPROFILE'] ?? Directory.systemTemp.path;
  final exportDir = Directory('$userProfile${sep}Documents${sep}CutFlow Exports');
  await exportDir.create(recursive: true);

  final safeName = project.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  final outPath =
      '${exportDir.path}$sep${safeName}_${DateTime.now().millisecondsSinceEpoch}.$format';

  final codecArgs = format == 'webm'
      ? ['-c:v', 'libvpx-vp9', '-crf', '28', '-b:v', '0', '-c:a', 'libopus']
      : [
          '-c:v',
          'libx264',
          '-preset',
          'fast',
          '-crf',
          '20',
          '-pix_fmt',
          'yuv420p',
          '-c:a',
          'aac',
          '-b:a',
          '192k',
          '-movflags',
          '+faststart',
        ];

  final args = [
    '-y',
    ...inputs,
    '-filter_complex',
    filters.join(';'),
    '-map',
    '[vout]',
    '-map',
    '[aout]',
    '-r',
    '$fps',
    '-t',
    totalDuration.toStringAsFixed(3),
    ...codecArgs,
    outPath,
  ];

  final proc = await Process.start(ffmpeg, args);
  final stderrBuf = StringBuffer();
  final timeRegex = RegExp(r'time=(\d+):(\d+):(\d+(?:\.\d+)?)');

  await proc.stderr.transform(utf8.decoder).forEach((chunk) {
    stderrBuf.write(chunk);
    final m = timeRegex.firstMatch(chunk);
    if (m != null) {
      final secs = int.parse(m.group(1)!) * 3600 +
          int.parse(m.group(2)!) * 60 +
          double.parse(m.group(3)!);
      final pct = ((secs / totalDuration) * 100).round().clamp(1, 99);
      onProgress?.call(pct);
    }
  });

  final code = await proc.exitCode;
  if (code != 0) {
    throw Exception('FFmpeg local falhou (código $code): ${stderrBuf.toString().substring(0, stderrBuf.length.clamp(0, 400))}');
  }

  onProgress?.call(100);
  return outPath;
}
