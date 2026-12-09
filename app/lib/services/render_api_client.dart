import '../models/editor_models.dart';
import 'render_api_io.dart' if (dart.library.html) 'render_api_web.dart' as impl;

class RenderJobStatus {
  const RenderJobStatus({
    required this.jobId,
    required this.status,
    required this.progress,
    required this.format,
    required this.filename,
    this.error,
    this.downloadUrl,
  });

  final String jobId;
  final String status; // queued | rendering | completed | failed
  final int progress;
  final String format;
  final String filename;
  final String? error;
  final String? downloadUrl;

  factory RenderJobStatus.fromJson(Map<String, dynamic> json) {
    return RenderJobStatus(
      jobId: json['jobId'] as String? ?? '',
      status: json['status'] as String? ?? 'unknown',
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      format: json['format'] as String? ?? 'mp4',
      filename: json['filename'] as String? ?? 'video.mp4',
      error: json['error'] as String?,
      downloadUrl: json['downloadUrl'] as String?,
    );
  }
}

class UploadedMediaResult {
  const UploadedMediaResult({
    required this.mediaId,
    required this.originalName,
    required this.mimeType,
    required this.duration,
    required this.hasVideo,
    required this.hasAudio,
    this.thumbnailUrl,
    this.waveform = const [],
  });

  final String mediaId;
  final String originalName;
  final String mimeType;
  final double duration;
  final bool hasVideo;
  final bool hasAudio;
  final String? thumbnailUrl;
  final List<double> waveform;

  factory UploadedMediaResult.fromJson(Map<String, dynamic> json) {
    return UploadedMediaResult(
      mediaId: json['mediaId'] as String? ?? generateId(),
      originalName: json['originalName'] as String? ?? 'Mídia',
      mimeType: json['mimeType'] as String? ?? '',
      duration: (json['duration'] as num?)?.toDouble() ?? 5.0,
      hasVideo: json['hasVideo'] as bool? ?? true,
      hasAudio: json['hasAudio'] as bool? ?? false,
      thumbnailUrl: json['thumbnailUrl'] as String?,
      waveform: (json['waveform'] as List<dynamic>? ?? [])
          .map((e) => (e as num).toDouble())
          .toList(),
    );
  }
}

class SilenceSegment {
  const SilenceSegment({required this.trimStart, required this.duration});
  final double trimStart;
  final double duration;
}

class RenderApiClient {
  RenderApiClient({this.baseUrl = 'http://localhost:3030'});

  final String baseUrl;

  bool get supportsWebFilePicker => impl.supportsWebFilePicker;

  Future<bool> checkHealth() => impl.checkHealth(baseUrl);

  Future<UploadedMediaResult?> pickAndUploadWebMedia() =>
      impl.pickAndUploadWebMedia(baseUrl: baseUrl);

  Future<void> uploadMedia({
    required String localPath,
    required String mediaId,
  }) =>
      impl.uploadMedia(baseUrl: baseUrl, localPath: localPath, mediaId: mediaId);

  Future<List<SilenceSegment>> detectSilences(String mediaId) =>
      impl.detectSilences(baseUrl: baseUrl, mediaId: mediaId);

  Future<List<VideoProject>> listProjects() => impl.listProjects(baseUrl);

  Future<void> saveProject(VideoProject project) =>
      impl.saveProject(baseUrl: baseUrl, project: project);

  Future<void> deleteProject(String projectId) =>
      impl.deleteProject(baseUrl: baseUrl, projectId: projectId);

  Future<RenderJobStatus> startRender({
    required VideoProject project,
    required ExportSettings settings,
  }) =>
      impl.startRender(baseUrl: baseUrl, project: project, settings: settings);

  Future<RenderJobStatus> getJobStatus(String jobId) =>
      impl.getJobStatus(baseUrl: baseUrl, jobId: jobId);

  Future<String> downloadExport({
    required String jobId,
    required String filename,
  }) =>
      impl.downloadExport(
        baseUrl: baseUrl,
        jobId: jobId,
        filename: filename,
      );
}
