import 'update_service.dart';

bool get supportsWindowsAutoInstall => false;

Future<UpdateCheckResult> checkForUpdates({
  required String githubRepo,
  required String currentVersion,
}) async {
  return UpdateCheckResult(
    currentVersion: currentVersion,
    latestVersion: currentVersion,
    hasUpdate: false,
    releaseNotes: 'Na versão Web você já usa sempre a versão mais recente.',
  );
}

Future<String> downloadAndRunInstaller({
  required String downloadUrl,
  required String filename,
  void Function(double progress)? onProgress,
}) async {
  return downloadUrl;
}
