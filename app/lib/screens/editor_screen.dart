import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app/theme.dart';
import '../models/editor_models.dart';
import '../services/render_api_client.dart';
import '../state/editor_controller.dart';
import '../widgets/export/export_dialog.dart';
import '../widgets/inspector/inspector_panel.dart';
import '../widgets/media_bin/media_bin_panel.dart';
import '../widgets/preview/video_preview_canvas.dart';
import '../widgets/timeline/multi_track_timeline.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({
    super.key,
    required this.initialProject,
  });

  final VideoProject initialProject;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final EditorController _controller;
  int _desktopMediaTab = 0;

  @override
  void initState() {
    super.initState();
    _controller = EditorController(initialProject: widget.initialProject);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openExportDialog() {
    _controller.pause();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ExportDialog(controller: _controller),
    );
  }

  Future<void> _saveProject() async {
    try {
      await RenderApiClient().saveProject(_controller.project);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Projeto "${_controller.project.name}" salvo com sucesso!'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível salvar: verifique se o servidor está rodando.'),
        ),
      );
    }
  }

  Future<void> _renameProject() async {
    final ctrl = TextEditingController(text: _controller.project.name);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: CutFlowColors.bgPanel,
        title: const Text('Renomear Projeto', style: TextStyle(fontSize: 16)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nome do projeto'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      _controller.setProjectName(result);
    }
  }

  void _openMobileSheet({required Widget child}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CutFlowColors.bgPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.56,
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: CutFlowColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = CutFlowBreakpoints.isDesktop(context);

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.space): _controller.togglePlayPause,
        const SingleActivator(LogicalKeyboardKey.keyS): _controller.splitAtPlayhead,
        const SingleActivator(LogicalKeyboardKey.keyB, control: true): _controller.splitAtPlayhead,
        const SingleActivator(LogicalKeyboardKey.keyC, control: true): _controller.copySelectedClip,
        const SingleActivator(LogicalKeyboardKey.keyX, control: true): _controller.cutSelectedClip,
        const SingleActivator(LogicalKeyboardKey.keyV, control: true): _controller.pasteClipAtPlayhead,
        const SingleActivator(LogicalKeyboardKey.keyD, control: true): _controller.duplicateSelectedClip,
        const SingleActivator(LogicalKeyboardKey.keyM): _controller.addMarkerAtPlayhead,
        const SingleActivator(LogicalKeyboardKey.delete): _controller.deleteSelectedClip,
        const SingleActivator(LogicalKeyboardKey.delete, shift: true): _controller.rippleDeleteSelectedClip,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _controller.stepPlayhead(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _controller.stepPlayhead(1),
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): _controller.undo,
        const SingleActivator(LogicalKeyboardKey.keyY, control: true): _controller.redo,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: _buildTopBar(isDesktop),
          body: isDesktop ? _buildDesktopBody() : _buildMobileBody(),
          bottomNavigationBar: isDesktop ? null : _buildMobileDock(),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildTopBar(bool isDesktop) {
    return AppBar(
      toolbarHeight: isDesktop ? 56 : 50,
      backgroundColor: CutFlowColors.bgCanvas,
      leading: IconButton(
        tooltip: 'Voltar para Início',
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.pop(context),
      ),
      title: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => Row(
          children: [
            if (isDesktop) ...[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  gradient: CutFlowColors.brandGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.movie_filter_rounded, color: Colors.white, size: 17),
              ),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: InkWell(
                onTap: _renameProject,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: CutFlowColors.bgPanel,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: CutFlowColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          _controller.project.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.edit_rounded, size: 13, color: CutFlowColors.textMuted),
                    ],
                  ),
                ),
              ),
            ),
            if (isDesktop) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: CutFlowColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: CutFlowColors.accent.withValues(alpha: 0.3)),
                ),
                child: Text(
                  '${_controller.project.aspectRatio.code} • 1080p',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: CutFlowColors.accent,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (isDesktop) ...[
          ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: CutFlowColors.bgPanel,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: CutFlowColors.border),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Desfazer (Ctrl+Z)',
                    visualDensity: VisualDensity.compact,
                    onPressed: _controller.canUndo ? _controller.undo : null,
                    icon: const Icon(Icons.undo_rounded, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Refazer (Ctrl+Y)',
                    visualDensity: VisualDensity.compact,
                    onPressed: _controller.canRedo ? _controller.redo : null,
                    icon: const Icon(Icons.redo_rounded, size: 18),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        IconButton(
          tooltip: 'Salvar Projeto',
          onPressed: _saveProject,
          icon: const Icon(Icons.save_rounded, size: 20, color: CutFlowColors.accent),
        ),
        const SizedBox(width: 6),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: InkWell(
            onTap: _openExportDialog,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 16 : 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                gradient: CutFlowColors.brandGradient,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: CutFlowColors.accentPrimary.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.rocket_launch_rounded, size: 15, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    'Exportar',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopBody() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
      child: Column(
        children: [
          // Upper Floating Pro Studio Workspace
          Expanded(
            flex: 6,
            child: Row(
              children: [
                // Pro Left Icon Rail
                StudioPanel(
                  radius: 14,
                  child: SizedBox(
                    width: 58,
                    child: Column(
                      children: [
                        const SizedBox(height: 10),
                        _RailButton(
                          icon: Icons.perm_media_rounded,
                          label: 'Mídia',
                          active: _desktopMediaTab == 0,
                          onTap: () => setState(() => _desktopMediaTab = 0),
                        ),
                        const SizedBox(height: 6),
                        _RailButton(
                          icon: Icons.title_rounded,
                          label: 'Texto',
                          active: _desktopMediaTab == 1,
                          onTap: () => setState(() => _desktopMediaTab = 1),
                        ),
                        const SizedBox(height: 6),
                        _RailButton(
                          icon: Icons.auto_awesome_rounded,
                          label: 'Stickers',
                          active: _desktopMediaTab == 2,
                          onTap: () => setState(() => _desktopMediaTab = 2),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Left: Media Bin, Text & Stickers
                SizedBox(
                  width: 280,
                  child: StudioPanel(
                    child: MediaBinPanel(
                      controller: _controller,
                      initialTab: _desktopMediaTab,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Center: Live Video Preview Canvas
                Expanded(
                  child: StudioPanel(
                    child: VideoPreviewCanvas(controller: _controller),
                  ),
                ),
                const SizedBox(width: 8),
                // Right: Properties Inspector
                SizedBox(
                  width: 310,
                  child: StudioPanel(
                    child: InspectorPanel(controller: _controller),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Bottom: Full-width Multi-Track Timeline Card
          Expanded(
            flex: 4,
            child: StudioPanel(
              child: MultiTrackTimeline(controller: _controller),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBody() {
    return Column(
      children: [
        // Top: Preview Canvas
        Expanded(
          flex: 5,
          child: VideoPreviewCanvas(controller: _controller, compact: true),
        ),
        // Middle: Multi-Track Timeline
        Expanded(
          flex: 5,
          child: MultiTrackTimeline(controller: _controller, compact: true),
        ),
      ],
    );
  }

  Widget _buildMobileDock() {
    return Container(
      height: 62,
      decoration: const BoxDecoration(
        color: CutFlowColors.bgPanel,
        border: Border(top: BorderSide(color: CutFlowColors.border)),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        children: [
          _MobileDockButton(
            icon: Icons.perm_media_rounded,
            label: 'Mídia',
            onTap: () => _openMobileSheet(
              child: MediaBinPanel(
                controller: _controller,
                initialTab: 0,
                onItemAdded: () => Navigator.pop(context),
              ),
            ),
          ),
          _MobileDockButton(
            icon: Icons.title_rounded,
            label: 'Texto',
            onTap: () => _openMobileSheet(
              child: MediaBinPanel(
                controller: _controller,
                initialTab: 1,
                onItemAdded: () => Navigator.pop(context),
              ),
            ),
          ),
          _MobileDockButton(
            icon: Icons.auto_awesome_rounded,
            label: 'Stickers',
            onTap: () => _openMobileSheet(
              child: MediaBinPanel(
                controller: _controller,
                initialTab: 2,
                onItemAdded: () => Navigator.pop(context),
              ),
            ),
          ),
          _MobileDockButton(
            icon: Icons.tune_rounded,
            label: 'Editar',
            onTap: () => _openMobileSheet(
              child: InspectorPanel(controller: _controller, initialTab: 0),
            ),
          ),
          _MobileDockButton(
            icon: Icons.color_lens_rounded,
            label: 'Filtros',
            onTap: () => _openMobileSheet(
              child: InspectorPanel(controller: _controller, initialTab: 1),
            ),
          ),
          _MobileDockButton(
            icon: Icons.animation_rounded,
            label: 'Transições',
            onTap: () => _openMobileSheet(
              child: InspectorPanel(controller: _controller, initialTab: 3),
            ),
          ),
        ],
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 46,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? CutFlowColors.accent.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: active
              ? Border.all(color: CutFlowColors.accent.withValues(alpha: 0.45))
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: active ? CutFlowColors.accent : CutFlowColors.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? CutFlowColors.textPrimary : CutFlowColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileDockButton extends StatelessWidget {
  const _MobileDockButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: CutFlowColors.textPrimary),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                color: CutFlowColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
