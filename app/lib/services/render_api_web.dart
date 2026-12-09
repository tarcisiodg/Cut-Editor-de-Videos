// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import '../models/editor_models.dart';
import 'render_api_client.dart';

const bool supportsWebFilePicker = true;

String _cleanBase(String baseUrl) =>
    baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;

Future<bool> checkHealth(String baseUrl) async {
  try {
    final req = await html.HttpRequest.request(
      '${_cleanBase(baseUrl)}/api/health',
      method: 'GET',
    );
    return req.status == 200;
  } catch (_) {
    return false;
  }
}

Future<UploadedMediaResult?> pickAndUploadWebMedia({
  required String baseUrl,
}) async {
  final completer = Completer<UploadedMediaResult?>();
  final input = html.FileUploadInputElement()
    ..accept = 'video/*,audio/*,image/*';
  input.click();

  input.onChange.listen((_) async {
    final files = input.files;
    if (files == null || files.isEmpty) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.first;
    final mediaId = generateId();
    final formData = html.FormData()
      ..append('mediaId', mediaId)
      ..appendBlob('file', file, file.name);

    try {
      final req = await html.HttpRequest.request(
        '${_cleanBase(baseUrl)}/api/media/upload',
        method: 'POST',
        sendData: formData,
      );
      if (req.status != null && req.status! >= 200 && req.status! < 300) {
        final json = jsonDecode(req.responseText ?? '{}') as Map<String, dynamic>;
        if (!completer.isCompleted) {
          completer.complete(UploadedMediaResult.fromJson(json));
        }
      } else {
        if (!completer.isCompleted) completer.complete(null);
      }
    } catch (_) {
      if (!completer.isCompleted) completer.complete(null);
    }
  });

  return completer.future;
}

Future<void> uploadMedia({
  required String baseUrl,
  required String localPath,
  required String mediaId,
}) async {}

Future<List<SilenceSegment>> detectSilences({
  required String baseUrl,
  required String mediaId,
}) async {
  try {
    final req = await html.HttpRequest.request(
      '${_cleanBase(baseUrl)}/api/media/$mediaId/detect-silences',
      method: 'POST',
      requestHeaders: {'Content-Type': 'application/json'},
      sendData: jsonEncode({'noiseDb': -30, 'minSilenceDur': 0.4}),
    );
    if (req.status != 200) return [];
    final data = jsonDecode(req.responseText ?? '{}') as Map<String, dynamic>;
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
  }
}

Future<List<VideoProject>> listProjects(String baseUrl) async {
  try {
    final req = await html.HttpRequest.request(
      '${_cleanBase(baseUrl)}/api/projects',
      method: 'GET',
    );
    if (req.status != 200) return [];
    final data = jsonDecode(req.responseText ?? '{}') as Map<String, dynamic>;
    return (data['projects'] as List<dynamic>? ?? [])
        .map((e) => VideoProject.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
}

Future<void> saveProject({
  required String baseUrl,
  required VideoProject project,
}) async {
  final req = await html.HttpRequest.request(
    '${_cleanBase(baseUrl)}/api/projects',
    method: 'POST',
    requestHeaders: {'Content-Type': 'application/json'},
    sendData: jsonEncode(project.toJson()),
  );
  if (req.status == null || req.status! < 200 || req.status! >= 300) {
    throw Exception('Erro ao salvar projeto: ${req.status}');
  }
}

Future<void> deleteProject({
  required String baseUrl,
  required String projectId,
}) async {
  await html.HttpRequest.request(
    '${_cleanBase(baseUrl)}/api/projects/$projectId',
    method: 'DELETE',
  );
}

Future<RenderJobStatus> startRender({
  required String baseUrl,
  required VideoProject project,
  required ExportSettings settings,
}) async {
  final req = await html.HttpRequest.request(
    '${_cleanBase(baseUrl)}/api/render',
    method: 'POST',
    requestHeaders: {'Content-Type': 'application/json'},
    sendData: jsonEncode({
      'project': project.toJson(),
      'exportSettings': settings.toJson(),
    }),
  );
  if (req.status == null || req.status! < 200 || req.status! >= 300) {
    throw Exception('Erro ao iniciar renderização: ${req.status}');
  }
  return RenderJobStatus.fromJson(
    jsonDecode(req.responseText ?? '{}') as Map<String, dynamic>,
  );
}

Future<RenderJobStatus> getJobStatus({
  required String baseUrl,
  required String jobId,
}) async {
  final req = await html.HttpRequest.request(
    '${_cleanBase(baseUrl)}/api/render/$jobId',
    method: 'GET',
  );
  if (req.status != 200) {
    throw Exception('Erro ao consultar job: ${req.status}');
  }
  return RenderJobStatus.fromJson(
    jsonDecode(req.responseText ?? '{}') as Map<String, dynamic>,
  );
}

Future<String> downloadExport({
  required String baseUrl,
  required String jobId,
  required String filename,
}) async {
  final url = '${_cleanBase(baseUrl)}/api/render/$jobId/download';
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', filename)
    ..style.display = 'none';
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  return 'Download iniciado pelo navegador ($filename)';
}
