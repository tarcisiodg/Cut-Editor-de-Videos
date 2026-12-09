import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import '../models/editor_models.dart';
import 'local_ffmpeg_service.dart';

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

String _escapeDrawtext(String text) {
  return text
      .replaceAll(r'\', r'\\')
      .replaceAll(':', r'\:')
      .replaceAll("'", r"\'")
      .replaceAll('\n', r'\n');
}

List<String> _buildAtempoChain(double speed) {
  final clamped = speed.clamp(0.25, 4.0);
  if ((clamped - 1.0).abs() < 0.01) return const [];
  final filters = <String>[];
  double rem = clamped;
  while (rem > 2.0) {
    filters.add('atempo=2.0');
    rem /= 2.0;
  }
  while (rem < 0.5) {
    filters.add('atempo=0.5');
    rem /= 0.5;
  }
  filters.add('atempo=${rem.toStringAsFixed(4)}');
  return filters;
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

/// Opens the native OS File Explorer multi-select dialog on Windows.
Future<List<String>> pickLocalMediaFiles() async {
  if (!Platform.isWindows) return const [];

  const script = r'''
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
Add-Type -AssemblyName System.Windows.Forms
$dialog = New-Object System.Windows.Forms.OpenFileDialog
$dialog.Title = "Importar Mídias — CutFlow Studio"
$dialog.Filter = "Mídias (Vídeos, Áudios, Imagens)|*.mp4;*.mov;*.mkv;*.avi;*.webm;*.wmv;*.mp3;*.wav;*.m4a;*.aac;*.ogg;*.flac;*.png;*.jpg;*.jpeg;*.webp;*.bmp|Vídeos|*.mp4;*.mov;*.mkv;*.avi;*.webm;*.wmv|Áudios|*.mp3;*.wav;*.m4a;*.aac;*.ogg;*.flac|Imagens|*.png;*.jpg;*.jpeg;*.webp;*.bmp|Todos os arquivos|*.*"
$dialog.Multiselect = $true
if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
  $dialog.FileNames | ForEach-Object { Write-Output $_ }
}
''';

  try {
    final res = await Process.run(
      'powershell',
      ['-NoProfile', '-STA', '-Command', script],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    if (res.exitCode != 0) return const [];
    final out = (res.stdout as String).trim();
    if (out.isEmpty) return const [];
    return out
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  } catch (_) {
    return const [];
  }
}

TrackType _inferTypeFromExtension(String path) {
  final lower = path.toLowerCase();
  if (lower.endsWith('.mp3') ||
      lower.endsWith('.wav') ||
      lower.endsWith('.m4a') ||
      lower.endsWith('.aac') ||
      lower.endsWith('.ogg') ||
      lower.endsWith('.flac')) {
    return TrackType.audio;
  }
  if (lower.endsWith('.png') ||
      lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.webp') ||
      lower.endsWith('.bmp') ||
      lower.endsWith('.gif')) {
    return TrackType.image;
  }
  return TrackType.video;
}

/// Probes duration, generates a real thumbnail, and extracts audio waveform peaks via FFmpeg.
Future<LocalMediaInfo> analyzeLocalMedia(String filePath) async {
  final file = File(filePath);
  final name = file.uri.pathSegments.isNotEmpty
      ? file.uri.pathSegments.last
      : filePath.split(RegExp(r'[/\\]')).last;
  final type = _inferTypeFromExtension(filePath);

  double duration = type == TrackType.image ? 5.0 : 5.0;
  String? thumbPath = type == TrackType.image ? filePath : null;
  List<double> waveform = const [];

  final ffmpeg = await findFfmpegBinary();
  if (ffmpeg != null && await file.exists()) {
    // 1. Probe duration & streams
    try {
      final probe = await Process.run(ffmpeg, ['-i', filePath]);
      final stderr = probe.stderr?.toString() ?? '';
      final durMatch = RegExp(r'Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)')
          .firstMatch(stderr);
      if (durMatch != null && type != TrackType.image) {
        final secs = int.parse(durMatch.group(1)!) * 3600 +
            int.parse(durMatch.group(2)!) * 60 +
            double.parse(durMatch.group(3)!);
        if (secs > 0.05) duration = double.parse(secs.toStringAsFixed(2));
      }

      final hasAudio = RegExp(r'Stream #\d+:\d+.*Audio:', caseSensitive: false)
          .hasMatch(stderr);

      // 2. Generate video thumbnail
      if (type == TrackType.video) {
        final sep = Platform.pathSeparator;
        final thumbDir =
            Directory('${Directory.systemTemp.path}${sep}CutFlowThumbs');
        await thumbDir.create(recursive: true);
        final candidate =
            '${thumbDir.path}$sep${generateId()}.jpg';
        final tRes = await Process.run(ffmpeg, [
          '-y',
          '-i',
          filePath,
          '-ss',
          '00:00:00.2',
          '-vframes',
          '1',
          '-vf',
          'scale=480:-2',
          candidate,
        ]);
        if (tRes.exitCode == 0 && await File(candidate).exists()) {
          thumbPath = candidate;
        }
      }

      // 3. Extract real audio waveform peaks
      if (hasAudio && (type == TrackType.audio || type == TrackType.video)) {
        final wRes = await Process.run(
          ffmpeg,
          [
            '-i',
            filePath,
            '-ac',
            '1',
            '-ar',
            '2000',
            '-f',
            's16le',
            '-t',
            '90',
            'pipe:1',
          ],
          stdoutEncoding: null,
        );
        if (wRes.exitCode == 0 && wRes.stdout is List<int>) {
          final bytes = Uint8List.fromList(wRes.stdout as List<int>);
          final bd = ByteData.sublistView(bytes);
          final sampleCount = bytes.length ~/ 2;
          const bars = 44;
          if (sampleCount >= bars) {
            final step = sampleCount ~/ bars;
            final peaks = <int>[];
            int maxPeak = 1;
            for (int i = 0; i < bars; i++) {
              int localMax = 0;
              final start = i * step;
              final end = (start + step).clamp(0, sampleCount);
              final stride = (step ~/ 32).clamp(1, step);
              for (int s = start; s < end; s += stride) {
                final v = bd.getInt16(s * 2, Endian.little).abs();
                if (v > localMax) localMax = v;
              }
              if (localMax > maxPeak) maxPeak = localMax;
              peaks.add(localMax);
            }
            waveform = peaks
                .map((p) => (p / maxPeak).clamp(0.08, 1.0))
                .toList();
          }
        }
      }
    } catch (_) {}
  }

  return LocalMediaInfo(
    name: name,
    localPath: filePath,
    type: type,
    duration: duration,
    thumbnailPath: thumbPath,
    waveform: waveform,
  );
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
  int inputCount = 0;
  final filters = <String>[
    'color=c=black:s=${dims.width}x${dims.height}:d=${totalDuration.toStringAsFixed(3)}:r=$fps,format=rgba[base0]',
  ];

  String currentVideo = 'base0';
  int stage = 1;
  final audioLabels = <String>[];

  // 1. Video & Image tracks
  for (final track in project.tracks.where(
    (t) => !t.isHidden && (t.type == TrackType.video || t.type == TrackType.image),
  )) {
    for (final clip in track.clips) {
      final start = clip.startTime.clamp(0.0, 3600.0);
      final dur = clip.duration.clamp(0.05, 3600.0);
      final end = start + dur;
      final label = 'v_$stage';
      final chain = <String>[];

      final hasFile = clip.localPath != null &&
          clip.localPath!.isNotEmpty &&
          await File(clip.localPath!).exists();

      if (hasFile) {
        final idx = inputCount++;
        if (track.type == TrackType.image || clip.type == TrackType.image) {
          inputs.addAll(['-loop', '1', '-t', dur.toStringAsFixed(3), '-i', clip.localPath!]);
          chain.add('[$idx:v]fps=$fps');
        } else {
          inputs.addAll(['-i', clip.localPath!]);
          final srcDur = dur * clip.speed;
          chain.add(
            '[$idx:v]trim=start=${clip.trimStart.toStringAsFixed(3)}:duration=${srcDur.toStringAsFixed(3)},setpts=(PTS-STARTPTS)/${clip.speed.toStringAsFixed(4)},fps=$fps',
          );

          // Mix audio from unmuted video clips
          if (!clip.isMuted && !track.isMuted && clip.volume > 0.01) {
            final aLabel = 'va_$stage';
            final delayMs = (start * 1000).round();
            final aChain = <String>[
              'atrim=start=${clip.trimStart.toStringAsFixed(3)}:duration=${srcDur.toStringAsFixed(3)}',
              'asetpts=PTS-STARTPTS',
              ..._buildAtempoChain(clip.speed),
              if (clip.noiseReduction) 'afftdn=nf=-25',
              if (clip.audioFadeIn > 0.05) 'afade=t=in:st=0:d=${clip.audioFadeIn.toStringAsFixed(2)}',
              if (clip.audioFadeOut > 0.05)
                'afade=t=out:st=${(dur - clip.audioFadeOut).clamp(0.0, dur).toStringAsFixed(2)}:d=${clip.audioFadeOut.toStringAsFixed(2)}',
              'volume=${clip.volume.toStringAsFixed(3)}',
              'adelay=$delayMs|$delayMs',
            ];
            filters.add('[$idx:a?]${aChain.join(',')}[$aLabel]');
            audioLabels.add('[$aLabel]');
          }
        }
      } else {
        final color = _hexToFfmpeg(clip.demoColor).split('@').first;
        chain.add(
          'color=c=$color:s=${dims.width}x${dims.height}:d=${dur.toStringAsFixed(3)}:r=$fps',
        );
      }

      // Rotation, flips, reverse
      final rot = ((clip.rotation % 360) + 360) % 360;
      if (rot == 90) chain.add('transpose=1');
      if (rot == 180) chain.add('transpose=1,transpose=1');
      if (rot == 270) chain.add('transpose=2');
      if (clip.flipHorizontal) chain.add('hflip');
      if (clip.flipVertical) chain.add('vflip');
      if (clip.isReversed) chain.add('reverse');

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

  // 2. Text tracks
  for (final track in project.tracks.where((t) => !t.isHidden && t.type == TrackType.text)) {
    for (final clip in track.clips) {
      final txt = _escapeDrawtext(clip.text);
      if (txt.isEmpty) continue;
      final start = clip.startTime.clamp(0.0, 3600.0);
      final end = start + clip.duration.clamp(0.1, 3600.0);
      final fSize = ((clip.fontSize / 720) * dims.height).round().clamp(16, 180);
      final fColor = _hexToFfmpeg(clip.textColor, alpha: clip.opacity);
      final opts = <String>[
        "text='$txt'",
        'fontsize=$fSize',
        'fontcolor=$fColor',
        'x=(w*${clip.posX.toStringAsFixed(3)}-text_w/2)',
        'y=(h*${clip.posY.toStringAsFixed(3)}-text_h/2)',
        "enable='between(t,${start.toStringAsFixed(3)},${end.toStringAsFixed(3)})'",
      ];
      if (clip.backgroundColor.isNotEmpty && clip.backgroundColor != 'transparent') {
        opts.addAll([
          'box=1',
          'boxcolor=${_hexToFfmpeg(clip.backgroundColor, alpha: 0.72)}',
          'boxborderw=14',
        ]);
      }
      final next = 'base$stage';
      filters.add('[$currentVideo]drawtext=${opts.join(':')}[$next]');
      currentVideo = next;
      stage++;
    }
  }

  // 3. Dedicated Audio tracks
  for (final track in project.tracks.where((t) => !t.isMuted && t.type == TrackType.audio)) {
    for (final clip in track.clips) {
      if (clip.isMuted || clip.localPath == null || clip.localPath!.isEmpty) continue;
      if (!await File(clip.localPath!).exists()) continue;

      final idx = inputCount++;
      inputs.addAll(['-i', clip.localPath!]);
      final start = clip.startTime.clamp(0.0, 3600.0);
      final dur = clip.duration.clamp(0.05, 3600.0);
      final srcDur = dur * clip.speed;
      final delayMs = (start * 1000).round();
      final aLabel = 'a_$stage';
      final aChain = <String>[
        'atrim=start=${clip.trimStart.toStringAsFixed(3)}:duration=${srcDur.toStringAsFixed(3)}',
        'asetpts=PTS-STARTPTS',
        ..._buildAtempoChain(clip.speed),
        if (clip.noiseReduction) 'afftdn=nf=-25',
        if (clip.audioFadeIn > 0.05) 'afade=t=in:st=0:d=${clip.audioFadeIn.toStringAsFixed(2)}',
        if (clip.audioFadeOut > 0.05)
          'afade=t=out:st=${(dur - clip.audioFadeOut).clamp(0.0, dur).toStringAsFixed(2)}:d=${clip.audioFadeOut.toStringAsFixed(2)}',
        'volume=${clip.volume.toStringAsFixed(3)}',
        'adelay=$delayMs|$delayMs',
      ];
      filters.add('[$idx:a]${aChain.join(',')}[$aLabel]');
      audioLabels.add('[$aLabel]');
      stage++;
    }
  }

  filters.add('[$currentVideo]format=yuv420p[vout]');
  if (audioLabels.isNotEmpty) {
    filters.add(
      '${audioLabels.join('')}amix=inputs=${audioLabels.length}:duration=longest:dropout_transition=0,atrim=0:${totalDuration.toStringAsFixed(3)}[aout]',
    );
  } else {
    filters.add('anullsrc=r=44100:cl=stereo,atrim=0:${totalDuration.toStringAsFixed(3)}[aout]');
  }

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
    final err = stderrBuf.toString();
    final tail = err.length > 450 ? err.substring(err.length - 450) : err;
    throw Exception('FFmpeg local falhou (código $code): $tail');
  }

  onProgress?.call(100);
  return outPath;
}
