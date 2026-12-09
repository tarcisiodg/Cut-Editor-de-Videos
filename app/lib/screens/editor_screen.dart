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
        const SingleActivator(LogicalKeyboardKey.delete): _controller.deleteSelectedClip,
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
      toolbarHeight: isDesktop ? 52 : 48,
      leading: IconButton(
        tooltip: 'Voltar para Início',
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.pop(context),
      ),
      title: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => InkWell(
          onTap: _renameProject,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    _controller.project.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.edit_rounded, size: 14, color: CutFlowColors.textMuted),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (isDesktop) ...[
          ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => Row(
              children: [
                IconButton(
                  tooltip: 'Desfazer (Ctrl+Z)',
                  onPressed: _controller.canUndo ? _controller.undo : null,
                  icon: const Icon(Icons.undo_rounded, size: 20),
                ),
                IconButton(
                  tooltip: 'Refazer (Ctrl+Y)',
                  onPressed: _controller.canRedo ? _controller.redo : null,
                  icon: const Icon(Icons.redo_rounded, size: 20),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
        ],
        IconButton(
          tooltip: 'Salvar Projeto (Ctrl+S)',
          onPressed: _saveProject,
          icon: const Icon(Icons.save_rounded, size: 20, color: CutFlowColors.accent),
        ),
        const SizedBox(width: 4),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: FilledButton.icon(
            onPressed: _openExportDialog,
            style: FilledButton.styleFrom(
              backgroundColor: CutFlowColors.accentPrimary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 16 : 12,
                vertical: 8,
              ),
            ),
            icon: const Icon(Icons.file_upload_outlined, size: 17),
            label: Text(
              isDesktop ? 'Exportar' : 'Exportar',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopBody() {
    return Column(
      children: [
        // Upper 3-panel Studio Workspace
        Expanded(
          flex: 6,
          child: Row(
            children: [
              // Left: Media Bin, Text & Stickers
              SizedBox(
                width: 275,
                child: MediaBinPanel(controller: _controller),
              ),
              const VerticalDivider(width: 1),
              // Center: Live Video Preview Canvas
              Expanded(
                child: VideoPreviewCanvas(controller: _controller),
              ),
              const VerticalDivider(width: 1),
              // Right: Properties Inspector
              SizedBox(
                width: 300,
                child: InspectorPanel(controller: _controller),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Bottom: Multi-Track Timeline
        Expanded(
          flex: 4,
          child: MultiTrackTimeline(controller: _controller),
        ),
      ],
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
