import 'dart:async';
import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../models/editor_models.dart';
import '../../services/local_ffmpeg_service.dart';
import '../../services/render_api_client.dart';
import '../../state/editor_controller.dart';

class ExportDialog extends StatefulWidget {
  const ExportDialog({super.key, required this.controller});
  final EditorController controller;

  @override
  State<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<ExportDialog> {
  final TextEditingController _serverCtrl =
      TextEditingController(text: 'http://localhost:3030');

  ExportSettings _settings = const ExportSettings();
  bool _useLocalFfmpeg = false;
  bool _localFfmpegAvailable = false;
  bool _checkingHealth = true;
  bool _serverOnline = false;
  bool _isExporting = false;
  int _progress = 0;
  String _statusText = 'Verificando motor FFmpeg...';
  String? _savedPath;
  String? _error;

  @override
  void initState() {
    super.initState();
    _detectEngines();
  }

  Future<void> _detectEngines() async {
    if (LocalFfmpegService.isSupportedPlatform) {
      final bin = await LocalFfmpegService.findFfmpegBinary();
      if (mounted && bin != null) {
        setState(() {
          _localFfmpegAvailable = true;
          _useLocalFfmpeg = true;
          _checkingHealth = false;
          _serverOnline = true;
          _statusText = 'FFmpeg local embutido pronto (100% offline).';
        });
        return;
      }
    }
    await _checkServer();
  }

  @override
  void dispose() {
    _serverCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkServer() async {
    setState(() {
      _checkingHealth = true;
      _error = null;
    });
    final client = RenderApiClient(baseUrl: _serverCtrl.text.trim());
    final online = await client.checkHealth();
    if (!mounted) return;
    setState(() {
      _checkingHealth = false;
      _serverOnline = online;
      _statusText = online
          ? 'Servidor FFmpeg conectado e pronto.'
          : 'Servidor offline. Execute "npm start" na pasta server/.';
    });
  }

  Future<void> _startExport() async {
    if (_useLocalFfmpeg && _localFfmpegAvailable) {
      setState(() {
        _isExporting = true;
        _progress = 4;
        _error = null;
        _savedPath = null;
        _statusText = 'Renderizando localmente com FFmpeg nativo...';
      });
      try {
        final outPath = await LocalFfmpegService.renderLocally(
          project: widget.controller.project,
          settings: _settings,
          onProgress: (p) {
            if (!mounted) return;
            setState(() {
              _progress = p;
              _statusText = 'Renderizando localmente (FFmpeg)... $p%';
            });
          },
        );
        if (!mounted) return;
        setState(() {
          _isExporting = false;
          _progress = 100;
          _savedPath = outPath;
          _statusText = 'Vídeo exportado localmente com sucesso!';
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _isExporting = false;
          _error = e.toString();
          _statusText = 'Falha na renderização local.';
        });
      }
      return;
    }

    final baseUrl = _serverCtrl.text.trim();
    final client = RenderApiClient(baseUrl: baseUrl);

    setState(() {
      _isExporting = true;
      _progress = 4;
      _error = null;
      _savedPath = null;
      _statusText = 'Enviando mídias locais para o servidor...';
    });

    try {
      final project = widget.controller.project;
      // 1. Upload any local files referenced by clips
      final uploaded = <String>{};
      for (final track in project.tracks) {
        for (final clip in track.clips) {
          if (clip.localPath != null &&
              clip.localPath!.isNotEmpty &&
              clip.mediaId != null &&
              !uploaded.contains(clip.mediaId)) {
            await client.uploadMedia(
              localPath: clip.localPath!,
              mediaId: clip.mediaId!,
            );
            uploaded.add(clip.mediaId!);
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _progress = 12;
        _statusText = 'Renderizando vídeo com FFmpeg nativo...';
      });

      // 2. Create render job
      var job = await client.startRender(
        project: project,
        settings: _settings,
      );

      // 3. Poll until completed or failed
      while (job.status == 'queued' || job.status == 'rendering') {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        job = await client.getJobStatus(job.jobId);
        if (!mounted) return;
        setState(() {
          _progress = job.progress.clamp(12, 99);
          _statusText = 'Renderizando com FFmpeg... ${job.progress}%';
        });
      }

      if (job.status != 'completed') {
        throw Exception(job.error ?? 'Renderização falhou no servidor.');
      }

      if (!mounted) return;
      setState(() {
        _progress = 99;
        _statusText = 'Baixando arquivo final (${job.filename})...';
      });

      final localFile = await client.downloadExport(
        jobId: job.jobId,
        filename: job.filename,
      );

      if (!mounted) return;
      setState(() {
        _isExporting = false;
        _progress = 100;
        _savedPath = localFile;
        _statusText = 'Exportação concluída com sucesso!';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isExporting = false;
        _error = e.toString();
        _statusText = 'Falha na exportação.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final project = widget.controller.project;
    return AlertDialog(
      backgroundColor: CutFlowColors.bgPanel,
      title: Row(
        children: [
          const Icon(Icons.movie_creation_rounded, color: CutFlowColors.accent),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('Exportar Vídeo (FFmpeg)', style: TextStyle(fontSize: 17)),
          ),
          IconButton(
            onPressed: _isExporting ? null : () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Server URL + Health
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _serverCtrl,
                      enabled: !_isExporting,
                      decoration: const InputDecoration(
                        labelText: 'Servidor de Renderização',
                        hintText: 'http://localhost:3030',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Testar conexão',
                    onPressed: _isExporting ? null : _checkServer,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    _checkingHealth
                        ? Icons.hourglass_top_rounded
                        : _serverOnline
                            ? Icons.check_circle_rounded
                            : Icons.cloud_off_rounded,
                    size: 16,
                    color: _serverOnline ? CutFlowColors.success : CutFlowColors.warning,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _statusText,
                      style: TextStyle(
                        fontSize: 12,
                        color: _serverOnline
                            ? CutFlowColors.success
                            : CutFlowColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 22),

              // 1-Click Social Presets
              const Text(
                'Presets Rápidos',
                style: TextStyle(fontSize: 12, color: CutFlowColors.textSecondary),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('YouTube 1080p', style: TextStyle(fontSize: 11)),
                    onPressed: _isExporting
                        ? null
                        : () => setState(
                              () => _settings = const ExportSettings(
                                format: 'mp4',
                                resolution: '1080p',
                                fps: 30,
                                quality: 'high',
                              ),
                            ),
                  ),
                  ActionChip(
                    label: const Text('Reels / TikTok 60fps', style: TextStyle(fontSize: 11)),
                    onPressed: _isExporting
                        ? null
                        : () => setState(
                              () => _settings = const ExportSettings(
                                format: 'mp4',
                                resolution: '1080p',
                                fps: 60,
                                quality: 'high',
                              ),
                            ),
                  ),
                  ActionChip(
                    label: const Text('WhatsApp Leve', style: TextStyle(fontSize: 11)),
                    onPressed: _isExporting
                        ? null
                        : () => setState(
                              () => _settings = const ExportSettings(
                                format: 'mp4',
                                resolution: '720p',
                                fps: 24,
                                quality: 'low',
                              ),
                            ),
                  ),
                  ActionChip(
                    label: const Text('4K Master', style: TextStyle(fontSize: 11)),
                    onPressed: _isExporting
                        ? null
                        : () => setState(
                              () => _settings = const ExportSettings(
                                format: 'mp4',
                                resolution: '4k',
                                fps: 60,
                                quality: 'high',
                              ),
                            ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Format
              const Text('Formato', style: TextStyle(fontSize: 12, color: CutFlowColors.textSecondary)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('MP4 (H.264)'),
                    selected: _settings.format == 'mp4',
                    onSelected: _isExporting
                        ? null
                        : (_) => setState(() => _settings = _settings.copyWith(format: 'mp4')),
                  ),
                  ChoiceChip(
                    label: const Text('WebM (VP9)'),
                    selected: _settings.format == 'webm',
                    onSelected: _isExporting
                        ? null
                        : (_) => setState(() => _settings = _settings.copyWith(format: 'webm')),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Resolution
              const Text('Resolução', style: TextStyle(fontSize: 12, color: CutFlowColors.textSecondary)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: ['720p', '1080p', '4k'].map((res) {
                  return ChoiceChip(
                    label: Text(res.toUpperCase()),
                    selected: _settings.resolution == res,
                    onSelected: _isExporting
                        ? null
                        : (_) => setState(() => _settings = _settings.copyWith(resolution: res)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              // FPS
              const Text('Taxa de Quadros (FPS)', style: TextStyle(fontSize: 12, color: CutFlowColors.textSecondary)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [24, 30, 60].map((fps) {
                  return ChoiceChip(
                    label: Text('$fps FPS'),
                    selected: _settings.fps == fps,
                    onSelected: _isExporting
                        ? null
                        : (_) => setState(() => _settings = _settings.copyWith(fps: fps)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              // Summary Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CutFlowColors.bgCanvas,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: CutFlowColors.border),
                ),
                child: Text(
                  'Projeto: ${project.name}\n'
                  'Proporção: ${project.aspectRatio.code} • Duração: ${project.totalDuration.toStringAsFixed(1)}s',
                  style: const TextStyle(fontSize: 12, color: CutFlowColors.textSecondary),
                ),
              ),

              if (_isExporting || _progress > 0) ...[
                const SizedBox(height: 14),
                LinearProgressIndicator(
                  value: _progress / 100,
                  color: CutFlowColors.accent,
                  backgroundColor: CutFlowColors.bgElevated,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(6),
                ),
              ],

              if (_savedPath != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: CutFlowColors.success.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: CutFlowColors.success),
                  ),
                  child: SelectableText(
                    'Salvo em:\n$_savedPath',
                    style: const TextStyle(fontSize: 11.5, color: CutFlowColors.success),
                  ),
                ),
              ],

              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: CutFlowColors.danger.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: CutFlowColors.danger),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(fontSize: 11.5, color: CutFlowColors.danger),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isExporting ? null : () => Navigator.pop(context),
          child: const Text('Fechar'),
        ),
        FilledButton.icon(
          onPressed: _isExporting ? null : _startExport,
          icon: const Icon(Icons.rocket_launch_rounded, size: 17),
          label: Text(_isExporting ? 'Renderizando...' : 'Iniciar Exportação'),
        ),
      ],
    );
  }
}
