import 'dart:convert';
import 'dart:io';
import 'update_service.dart';

bool get supportsWindowsAutoInstall => Platform.isWindows;

Future<UpdateCheckResult> checkForUpdates({
  required String githubRepo,
  required String currentVersion,
}) async {
  final repo = githubRepo.trim();
  if (repo.isEmpty || !repo.contains('/')) {
    return UpdateCheckResult(
      currentVersion: currentVersion,
      latestVersion: currentVersion,
      hasUpdate: false,
      error: 'Informe o repositório no formato "usuario/repositorio".',
    );
  }

  final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
  try {
    final uri = Uri.parse('https://api.github.com/repos/$repo/releases/latest');
    final req = await client.getUrl(uri);
    req.headers.set(HttpHeaders.userAgentHeader, 'CutFlowStudio/$currentVersion');
    req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');

    final res = await req.close();
    final body = await res.transform(utf8.decoder).join();
    if (res.statusCode != 200) {
      return UpdateCheckResult(
        currentVersion: currentVersion,
        latestVersion: currentVersion,
        hasUpdate: false,
        error: 'Nenhuma release encontrada em $repo (HTTP ${res.statusCode}).',
      );
    }

    final json = jsonDecode(body) as Map<String, dynamic>;
    final tag = (json['tag_name'] as String? ?? currentVersion).trim();
    final notes = (json['body'] as String? ?? '').trim();
    final assets = (json['assets'] as List<dynamic>? ?? []);

    String? downloadUrl;
    String? assetName;
    for (final raw in assets) {
      final map = raw as Map<String, dynamic>;
      final name = (map['name'] as String? ?? '');
      if (name.toLowerCase().endsWith('.exe')) {
        downloadUrl = map['browser_download_url'] as String?;
        assetName = name;
        break;
      }
    }

    final hasUpdate = UpdateService.compareSemver(tag, currentVersion) > 0;
    return UpdateCheckResult(
      currentVersion: currentVersion,
      latestVersion: tag,
      hasUpdate: hasUpdate,
      releaseNotes: notes,
      downloadUrl: downloadUrl,
      assetName: assetName,
    );
  } catch (e) {
    return UpdateCheckResult(
      currentVersion: currentVersion,
      latestVersion: currentVersion,
      hasUpdate: false,
      error: 'Erro ao consultar atualizações: $e',
    );
  } finally {
    client.close(force: true);
  }
}

Future<String> downloadAndRunInstaller({
  required String downloadUrl,
  required String filename,
  void Function(double progress)? onProgress,
}) async {
  final client = HttpClient();
  try {
    final uri = Uri.parse(downloadUrl);
    final req = await client.getUrl(uri);
    final res = await req.close();
    if (res.statusCode != 200) {
      throw HttpException('Falha ao baixar instalador (HTTP ${res.statusCode}).');
    }

    final total = res.contentLength;
    int received = 0;

    final outDir = Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}CutFlowUpdates',
    );
    await outDir.create(recursive: true);
    final installerFile = File('${outDir.path}${Platform.pathSeparator}$filename');
    final sink = installerFile.openWrite();

    await for (final chunk in res) {
      sink.add(chunk);
      received += chunk.length;
      if (total > 0) {
        onProgress?.call((received / total).clamp(0.0, 1.0));
      }
    }
    await sink.close();

    if (Platform.isWindows) {
      await Process.start(
        installerFile.path,
        ['/SILENT', '/CLOSEAPPLICATIONS', '/RESTARTAPPLICATIONS'],
        mode: ProcessStartMode.detached,
      );
    }

    return installerFile.path;
  } finally {
    client.close(force: true);
  }
}
