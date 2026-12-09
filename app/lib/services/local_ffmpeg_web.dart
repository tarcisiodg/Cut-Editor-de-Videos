import '../models/editor_models.dart';
import 'local_ffmpeg_service.dart';

bool get isSupportedPlatform => false;

Future<String?> findFfmpegBinary() async => null;

Future<List<String>> pickLocalMediaFiles() async => const [];

Future<LocalMediaInfo> analyzeLocalMedia(String filePath) async {
  return LocalMediaInfo(
    name: filePath,
    localPath: filePath,
    type: TrackType.video,
    duration: 5.0,
  );
}

Future<String> renderLocally({
  required VideoProject project,
  required ExportSettings settings,
  void Function(int progress)? onProgress,
}) async {
  throw UnsupportedError('FFmpeg local disponível apenas no aplicativo Desktop.');
}
