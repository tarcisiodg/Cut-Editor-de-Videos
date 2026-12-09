import 'dart:convert';
import 'dart:io';
import '../models/editor_models.dart';
import 'render_api_client.dart';

const bool supportsWebFilePicker = false;

String _cleanBase(String baseUrl) =>
    baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;

Future<bool> checkHealth(String baseUrl) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  try {
    final uri = Uri.parse('${_cleanBase(baseUrl)}/api/health');
    final req = await client.getUrl(uri);
    final res = await req.close();
    return res.statusCode == 200;
  } catch (_) {
    return false;
  } finally {
    client.close(force: true);
  }
}

Future<UploadedMediaResult?> pickAndUploadWebMedia({
  required String baseUrl,
}) async =>
    null;

Future<void> uploadMedia({
  required String baseUrl,
  required String localPath,
  required String mediaId,
}) async {
  final file = File(localPath);
  if (!await file.exists()) return;

  final boundary = '----CutFlowBoundary${DateTime.now().millisecondsSinceEpoch}';
  final client = HttpClient();
  try {
    final uri = Uri.parse('${_cleanBase(baseUrl)}/api/media/upload');
    final req = await client.postUrl(uri);
    req.headers.set(
      HttpHeaders.contentTypeHeader,
      'multipart/form-data; boundary=$boundary',
    );

    final filename = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : 'media.bin';
    final fileBytes = await file.readAsBytes();

    req.write('--$boundary\r\n');
    req.write('Content-Disposition: form-data; name="mediaId"\r\n\r\n');
    req.write('$mediaId\r\n');

    req.write('--$boundary\r\n');
    req.write(
      'Content-Disposition: form-data; name="file"; filename="$filename"\r\n',
    );
    req.write('Content-Type: application/octet-stream\r\n\r\n');
    req.add(fileBytes);
    req.write('\r\n--$boundary--\r\n');

    final res = await req.close();
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final body = await res.transform(utf8.decoder).join();
      throw HttpException('Falha no upload ($mediaId): ${res.statusCode} $body');
    }
  } finally {
    client.close(force: true);
  }
}

Future<List<SilenceSegment>> detectSilences({
  required String baseUrl,
  required String mediaId,
}) async {
  final client = HttpClient();
  try {
    final uri = Uri.parse('${_cleanBase(baseUrl)}/api/media/$mediaId/detect-silences');
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode({'noiseDb': -30, 'minSilenceDur': 0.4}));
    final res = await req.close();
    if (res.statusCode != 200) return [];
    final body = await res.transform(utf8.decoder).join();
    final data = jsonDecode(body) as Map<String, dynamic>;
    return (data['segments'] as List<dynamic>? ?? [])
        .map(
          (e) => SilenceSegment(
            trimStart: (e['trimStart'] as num).toDouble(),
            duration: (e['duration'] as num).toDouble(),
          ),
        )
        .toList();
  } catch (_) {
    return [];
  } finally {
    client.close(force: true);
  }
}

Future<List<VideoProject>> listProjects(String baseUrl) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  try {
    final uri = Uri.parse('${_cleanBase(baseUrl)}/api/projects');
    final req = await client.getUrl(uri);
    final res = await req.close();
    if (res.statusCode != 200) return [];
    final body = await res.transform(utf8.decoder).join();
    final data = jsonDecode(body) as Map<String, dynamic>;
    return (data['projects'] as List<dynamic>? ?? [])
        .map((e) => VideoProject.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  } finally {
    client.close(force: true);
  }
}

Future<void> saveProject({
  required String baseUrl,
  required VideoProject project,
}) async {
  final client = HttpClient();
  try {
    final uri = Uri.parse('${_cleanBase(baseUrl)}/api/projects');
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode(project.toJson()));
    final res = await req.close();
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException('Erro ao salvar projeto: ${res.statusCode}');
    }
  } finally {
    client.close(force: true);
  }
}

Future<void> deleteProject({
  required String baseUrl,
  required String projectId,
}) async {
  final client = HttpClient();
  try {
    final uri = Uri.parse('${_cleanBase(baseUrl)}/api/projects/$projectId');
    final req = await client.deleteUrl(uri);
    await req.close();
  } finally {
    client.close(force: true);
  }
}

Future<RenderJobStatus> startRender({
  required String baseUrl,
  required VideoProject project,
  required ExportSettings settings,
}) async {
  final client = HttpClient();
  try {
    final uri = Uri.parse('${_cleanBase(baseUrl)}/api/render');
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    req.write(
      jsonEncode({
        'project': project.toJson(),
        'exportSettings': settings.toJson(),
      }),
    );

    final res = await req.close();
    final body = await res.transform(utf8.decoder).join();
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException('Erro ao iniciar renderização: ${res.statusCode} $body');
    }
    return RenderJobStatus.fromJson(jsonDecode(body) as Map<String, dynamic>);
  } finally {
    client.close(force: true);
  }
}

Future<RenderJobStatus> getJobStatus({
  required String baseUrl,
  required String jobId,
}) async {
  final client = HttpClient();
  try {
    final uri = Uri.parse('${_cleanBase(baseUrl)}/api/render/$jobId');
    final req = await client.getUrl(uri);
    final res = await req.close();
    final body = await res.transform(utf8.decoder).join();
    if (res.statusCode != 200) {
      throw HttpException('Erro ao consultar job: ${res.statusCode} $body');
    }
    return RenderJobStatus.fromJson(jsonDecode(body) as Map<String, dynamic>);
  } finally {
    client.close(force: true);
  }
}

Future<String> downloadExport({
  required String baseUrl,
  required String jobId,
  required String filename,
}) async {
  final client = HttpClient();
  try {
    final uri = Uri.parse('${_cleanBase(baseUrl)}/api/render/$jobId/download');
    final req = await client.getUrl(uri);
    final res = await req.close();
    if (res.statusCode != 200) {
      throw HttpException('Erro ao baixar vídeo exportado: ${res.statusCode}');
    }
    final outDir =
        Directory('${Directory.systemTemp.path}${Platform.pathSeparator}CutFlowExports');
    await outDir.create(recursive: true);
    final outFile = File('${outDir.path}${Platform.pathSeparator}$filename');
    final sink = outFile.openWrite();
    await res.pipe(sink);
    await sink.close();
    return outFile.path;
  } finally {
    client.close(force: true);
  }
}
