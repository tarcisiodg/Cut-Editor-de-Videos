import '../models/editor_models.dart';
import 'local_ffmpeg_io.dart'
    if (dart.library.html) 'local_ffmpeg_web.dart' as impl;

class LocalMediaInfo {
  const LocalMediaInfo({
    required this.name,
    required this.localPath,
    required this.type,
    required this.duration,
    this.thumbnailPath,
    this.waveform = const [],
  });

  final String name;
  final String localPath;
  final TrackType type;
  final double duration;
  final String? thumbnailPath;
  final List<double> waveform;
}

class LocalFfmpegService {
  static bool get isSupportedPlatform => impl.isSupportedPlatform;

  static Future<String?> findFfmpegBinary() => impl.findFfmpegBinary();

  static Future<List<String>> pickLocalMediaFiles() =>
      impl.pickLocalMediaFiles();

  static Future<LocalMediaInfo> analyzeLocalMedia(String filePath) =>
      impl.analyzeLocalMedia(filePath);

  static Future<String> renderLocally({
    required VideoProject project,
    required ExportSettings settings,
    void Function(int progress)? onProgress,
  }) =>
      impl.renderLocally(
        project: project,
        settings: settings,
        onProgress: onProgress,
      );
}
