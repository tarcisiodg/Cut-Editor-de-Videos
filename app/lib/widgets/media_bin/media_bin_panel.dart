import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../models/editor_models.dart';
import '../../services/local_ffmpeg_service.dart';
import '../../services/render_api_client.dart';
import '../../state/editor_controller.dart';
import '../common/media_thumb_image.dart';
import '../preview/video_preview_canvas.dart';

class MediaBinPanel extends StatefulWidget {
  const MediaBinPanel({
    super.key,
    required this.controller,
    this.initialTab = 0,
    this.onItemAdded,
  });

  final EditorController controller;
  final int initialTab;
  final VoidCallback? onItemAdded;

  @override
  State<MediaBinPanel> createState() => _MediaBinPanelState();
}

class _MediaBinPanelState extends State<MediaBinPanel>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
  }

  @override
  void didUpdateWidget(covariant MediaBinPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tabController.animateTo(widget.initialTab.clamp(0, 2));
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _handleImportMedia() async {
    // 1. Desktop (Windows): Real native File Explorer multi-select dialog + local FFmpeg analysis
    if (LocalFfmpegService.isSupportedPlatform) {
      setState(() => _uploading = true);
      try {
        final paths = await LocalFfmpegService.pickLocalMediaFiles();
        if (!mounted) return;
        if (paths.isEmpty) return;

        for (final path in paths) {
          final info = await LocalFfmpegService.analyzeLocalMedia(path);
          if (!mounted) return;
          widget.controller.addAnalyzedLocalMedia(info);
        }
        widget.onItemAdded?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              paths.length == 1
                  ? 'Mídia importada e adicionada na timeline!'
                  : '${paths.length} mídias importadas na timeline!',
            ),
          ),
        );
      } finally {
        if (mounted) setState(() => _uploading = false);
      }
      return;
    }

    // 2. Web: Native browser file picker + upload to FFmpeg backend
    final api = RenderApiClient();
    if (api.supportsWebFilePicker) {
      setState(() => _uploading = true);
      try {
        final uploaded = await api.pickAndUploadWebMedia();
        if (!mounted) return;
        if (uploaded != null) {
          widget.controller.addUploadedMedia(uploaded);
          widget.onItemAdded?.call();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Mídia "${uploaded.originalName}" analisada (${uploaded.duration.toStringAsFixed(1)}s)!',
              ),
            ),
          );
          return;
        }
      } finally {
        if (mounted) setState(() => _uploading = false);
      }
      return;
    }

    // 3. Fallback manual dialog
    await _showImportLocalDialog();
  }

  Future<void> _showAutoCaptionsDialog() async {
    final scriptCtrl = TextEditingController(
      text: 'Bem-vindo ao CutFlow Studio!\nEdite vídeos no celular e no desktop.\nExporte em 4K com FFmpeg nativo.',
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: CutFlowColors.bgPanel,
        title: const Text('Legendas Automáticas (Sincronizadas)', style: TextStyle(fontSize: 16)),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cole o roteiro ou falas abaixo. Cada frase será dividida em legendas sincronizadas na timeline a partir do playhead.',
                style: TextStyle(fontSize: 12, color: CutFlowColors.textSecondary),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: scriptCtrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Digite ou cole seu roteiro aqui...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.subtitles_rounded, size: 16),
            label: const Text('Gerar Legendas'),
          ),
        ],
      ),
    );
    if (confirmed == true && scriptCtrl.text.trim().isNotEmpty) {
      final count = widget.controller.generateAutoCaptions(scriptCtrl.text);
      widget.onItemAdded?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$count legendas sincronizadas adicionadas na timeline!')),
        );
      }
    }
  }

  Future<void> _showImportLocalDialog() async {
    final pathCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    TrackType selectedType = TrackType.video;
    double duration = 5.0;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: CutFlowColors.bgPanel,
          title: const Text('Importar Mídia Local', style: TextStyle(fontSize: 16)),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nome do clipe',
                    hintText: 'Ex: Viagem Praia.mp4',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: pathCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Caminho do arquivo (MP4, PNG, MP3...)',
                    hintText: r'C:\Videos\clip.mp4',
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Tipo de Pista', style: TextStyle(fontSize: 12, color: CutFlowColors.textSecondary)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [TrackType.video, TrackType.image, TrackType.audio].map((t) {
                    return ChoiceChip(
                      label: Text(t.label),
                      selected: selectedType == t,
                      onSelected: (_) => setState(() => selectedType = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('Duração inicial:', style: TextStyle(fontSize: 12)),
                    const Spacer(),
                    Text('${duration.toStringAsFixed(1)}s', style: const TextStyle(color: CutFlowColors.accent)),
                  ],
                ),
                Slider(
                  value: duration,
                  min: 1.0,
                  max: 30.0,
                  onChanged: (v) => setState(() => duration = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Importar'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final path = pathCtrl.text.trim();
      final name = nameCtrl.text.trim().isNotEmpty
          ? nameCtrl.text.trim()
          : (path.isNotEmpty ? path.split(RegExp(r'[/\\]')).last : 'Mídia Local');
      widget.controller.importLocalMedia(
        name: name,
        localPath: path,
        type: selectedType,
        duration: duration,
      );
      widget.onItemAdded?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final mediaBin = widget.controller.project.mediaBin;
        return Container(
          color: CutFlowColors.bgPanel,
          child: Column(
            children: [
              // Modern Segmented Pill Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: CutFlowColors.bgCanvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: CutFlowColors.border),
                  ),
                  child: AnimatedBuilder(
                    animation: _tabController,
                    builder: (context, _) {
                      const tabs = [
                        (Icons.perm_media_rounded, 'Mídia'),
                        (Icons.title_rounded, 'Texto'),
                        (Icons.auto_awesome_rounded, 'Stickers'),
                      ];
                      return Row(
                        children: [
                          for (int i = 0; i < tabs.length; i++)
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _tabController.animateTo(i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                                  decoration: BoxDecoration(
                                    color: _tabController.index == i
                                        ? CutFlowColors.bgElevated
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(7),
                                    border: _tabController.index == i
                                        ? Border.all(
                                            color: CutFlowColors.accent.withValues(alpha: 0.45),
                                          )
                                        : null,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        tabs[i].$1,
                                        size: 13,
                                        color: _tabController.index == i
                                            ? CutFlowColors.accent
                                            : CutFlowColors.textMuted,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        tabs[i].$2,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: _tabController.index == i
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: _tabController.index == i
                                              ? CutFlowColors.textPrimary
                                              : CutFlowColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // 1. Media Library Tab (2-column visual studio grid)
                    Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: InkWell(
                            onTap: _uploading ? null : _handleImportMedia,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    CutFlowColors.accentPrimary.withValues(alpha: 0.18),
                                    CutFlowColors.accent.withValues(alpha: 0.12),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: CutFlowColors.accent.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _uploading
                                      ? const SizedBox(
                                          width: 15,
                                          height: 15,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: CutFlowColors.accent,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.cloud_upload_rounded,
                                          size: 18,
                                          color: CutFlowColors.accent,
                                        ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _uploading ? 'Analisando mídia...' : 'Importar Mídia',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: CutFlowColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: mediaBin.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(14),
                                          decoration: BoxDecoration(
                                            color: CutFlowColors.bgCard,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: CutFlowColors.border),
                                          ),
                                          child: const Icon(
                                            Icons.video_library_outlined,
                                            size: 28,
                                            color: CutFlowColors.accent,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        const Text(
                                          'Sua biblioteca está vazia',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        const Text(
                                          'Clique em "Importar Mídia" acima para escolher vídeos, áudios ou imagens do seu computador.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: CutFlowColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : GridView.builder(
                            padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: 1.05,
                            ),
                            itemCount: mediaBin.length,
                            itemBuilder: (context, index) {
                              final item = mediaBin[index];
                              final color = parseHexColor(item.demoColor);
                              final darker = HSLColor.fromColor(color)
                                  .withLightness(0.18)
                                  .toColor();
                              return InkWell(
                                onTap: () {
                                  widget.controller.addMediaToTimeline(item);
                                  widget.onItemAdded?.call();
                                },
                                borderRadius: BorderRadius.circular(11),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: CutFlowColors.bgCard,
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(color: CutFlowColors.border),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      // Visual Thumbnail Area
                                      Expanded(
                                        child: Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [color.withValues(alpha: 0.78), darker],
                                            ),
                                          ),
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              if (item.thumbnailUrl != null &&
                                                  item.thumbnailUrl!.isNotEmpty)
                                                buildMediaImage(item.thumbnailUrl!),
                                              Center(
                                                child: Container(
                                                  padding: const EdgeInsets.all(7),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black.withValues(alpha: 0.35),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Icon(
                                                    item.type == TrackType.audio
                                                        ? Icons.graphic_eq_rounded
                                                        : item.type == TrackType.image
                                                            ? Icons.image_rounded
                                                            : Icons.play_arrow_rounded,
                                                    size: 18,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                              // Duration badge
                                              Positioned(
                                                right: 5,
                                                bottom: 5,
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black.withValues(alpha: 0.68),
                                                    borderRadius: BorderRadius.circular(5),
                                                  ),
                                                  child: Text(
                                                    '${item.duration.toStringAsFixed(1)}s',
                                                    style: const TextStyle(
                                                      fontSize: 9.5,
                                                      fontFamily: 'monospace',
                                                      fontWeight: FontWeight.w700,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              // Add (+) corner badge
                                              Positioned(
                                                top: 5,
                                                right: 5,
                                                child: Container(
                                                  width: 20,
                                                  height: 20,
                                                  decoration: BoxDecoration(
                                                    color: CutFlowColors.accent.withValues(alpha: 0.9),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.add_rounded,
                                                    size: 14,
                                                    color: Color(0xFF041016),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      // Title Footer
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(7, 5, 7, 6),
                                        child: Text(
                                          item.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                    // 2. Text Presets Tab
                    ListView(
                      padding: const EdgeInsets.all(10),
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _showAutoCaptionsDialog,
                            style: FilledButton.styleFrom(
                              backgroundColor: CutFlowColors.trackText,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                            label: const Text('Gerar Legendas Automáticas'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _TextTemplateCard(
                          title: 'Título Impacto',
                          subtitle: 'Animação Pop • Centro',
                          previewColor: '#FFFFFF',
                          onTap: () {
                            widget.controller.addTextClip(
                              text: 'SEU TÍTULO AQUI',
                              fontSize: 44,
                              textColor: '#FFFFFF',
                              backgroundColor: '#0B0D12',
                              animation: TextAnimationType.pop,
                              posY: 0.45,
                            );
                            widget.onItemAdded?.call();
                          },
                        ),
                        const SizedBox(height: 8),
                        _TextTemplateCard(
                          title: 'Legenda Inferior',
                          subtitle: 'Animação Subir • Rodapé',
                          previewColor: '#22D3EE',
                          onTap: () {
                            widget.controller.addTextClip(
                              text: 'Legenda dinâmica do vídeo',
                              fontSize: 28,
                              textColor: '#22D3EE',
                              backgroundColor: '#131722',
                              animation: TextAnimationType.slideUp,
                              posY: 0.84,
                            );
                            widget.onItemAdded?.call();
                          },
                        ),
                        const SizedBox(height: 8),
                        _TextTemplateCard(
                          title: 'Chamada Viral',
                          subtitle: 'Amarelo Destaque • Digitação',
                          previewColor: '#FACC15',
                          onTap: () {
                            widget.controller.addTextClip(
                              text: 'INSCREVA-SE AGORA!',
                              fontSize: 34,
                              textColor: '#FACC15',
                              backgroundColor: '#0B0D12',
                              animation: TextAnimationType.typewriter,
                              posY: 0.25,
                            );
                            widget.onItemAdded?.call();
                          },
                        ),
                      ],
                    ),

                    // 3. Stickers Tab
                    GridView.count(
                      padding: const EdgeInsets.all(10),
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.5,
                      children: [
                        for (final item in const [
                          ('Destaque', 'bolt', '#F59E0B'),
                          ('Favorito', 'star', '#FACC15'),
                          ('Curtir', 'heart', '#F43F5E'),
                          ('Em Alta', 'fire', '#EA580C'),
                          ('Música', 'music', '#10B981'),
                          ('Verificado', 'verified', '#22D3EE'),
                          ('Magia', 'sparkle', '#A855F7'),
                          ('REC', 'camera', '#EF4444'),
                        ])
                          InkWell(
                            onTap: () {
                              widget.controller.addStickerClip(
                                name: item.$1,
                                iconKey: item.$2,
                                colorHex: item.$3,
                              );
                              widget.onItemAdded?.call();
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              decoration: BoxDecoration(
                                color: CutFlowColors.bgCard,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: CutFlowColors.border),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    resolveStickerIcon(item.$2),
                                    color: parseHexColor(item.$3),
                                    size: 24,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.$1,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TextTemplateCard extends StatelessWidget {
  const _TextTemplateCard({
    required this.title,
    required this.subtitle,
    required this.previewColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String previewColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: CutFlowColors.bgCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: CutFlowColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: parseHexColor(previewColor),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: CutFlowColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.add_circle_outline_rounded, color: CutFlowColors.accent),
          ],
        ),
      ),
    );
  }
}
