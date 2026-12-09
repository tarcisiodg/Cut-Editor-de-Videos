import '../models/editor_models.dart';

bool get isSupportedPlatform => false;

Future<String?> findFfmpegBinary() async => null;

Future<String> renderLocally({
  required VideoProject project,
  required ExportSettings settings,
  void Function(int progress)? onProgress,
}) async {
  throw UnsupportedError('FFmpeg local disponível apenas no aplicativo Desktop.');
}
