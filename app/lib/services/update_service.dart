import 'update_service_io.dart'
    if (dart.library.html) 'update_service_web.dart' as impl;

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.currentVersion,
    required this.latestVersion,
    required this.hasUpdate,
    this.releaseNotes = '',
    this.downloadUrl,
    this.assetName,
    this.error,
  });

  final String currentVersion;
  final String latestVersion;
  final bool hasUpdate;
  final String releaseNotes;
  final String? downloadUrl;
  final String? assetName;
  final String? error;
}

class UpdateService {
  static bool get supportsWindowsAutoInstall => impl.supportsWindowsAutoInstall;

  static int compareSemver(String a, String b) {
    List<int> parse(String v) => v
        .replaceFirst(RegExp(r'^v', caseSensitive: false), '')
        .split('+')
        .first
        .split('-')
        .first
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();

    final pa = parse(a);
    final pb = parse(b);
    for (int i = 0; i < 3; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  static Future<UpdateCheckResult> checkForUpdates({
    required String githubRepo,
    required String currentVersion,
  }) =>
      impl.checkForUpdates(
        githubRepo: githubRepo,
        currentVersion: currentVersion,
      );

  static Future<String> downloadAndRunInstaller({
    required String downloadUrl,
    required String filename,
    void Function(double progress)? onProgress,
  }) =>
      impl.downloadAndRunInstaller(
        downloadUrl: downloadUrl,
        filename: filename,
        onProgress: onProgress,
      );
}
