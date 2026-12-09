import '../models/editor_models.dart';
import 'local_ffmpeg_io.dart'
    if (dart.library.html) 'local_ffmpeg_web.dart' as impl;

class LocalFfmpegService {
  static bool get isSupportedPlatform => impl.isSupportedPlatform;

  static Future<String?> findFfmpegBinary() => impl.findFfmpegBinary();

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
