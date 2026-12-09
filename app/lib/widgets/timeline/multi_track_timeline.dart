import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/theme.dart';
import '../../models/editor_models.dart';
import '../../state/editor_controller.dart';

class MultiTrackTimeline extends StatefulWidget {
  const MultiTrackTimeline({
    super.key,
    required this.controller,
    this.compact = false,
  });

  final EditorController controller;
  final bool compact;

  @override
  State<MultiTrackTimeline> createState() => _MultiTrackTimelineState();
}

class _MultiTrackTimelineState extends State<MultiTrackTimeline> {
  final ScrollController _hScroll = ScrollController();

  @override
  void dispose() {
    _hScroll.dispose();
    super.dispose();
  }

  Color _trackColor(TrackType type) {
    switch (type) {
      case TrackType.video:
        return CutFlowColors.trackVideo;
      case TrackType.image:
        return CutFlowColors.trackImage;
      case TrackType.text:
        return CutFlowColors.trackText;
      case TrackType.audio:
        return CutFlowColors.trackAudio;
    }
  }

  IconData _trackIcon(TrackType type) {
    switch (type) {
      case TrackType.video:
        return Icons.videocam_rounded;
      case TrackType.image:
        return Icons.layers_rounded;
      case TrackType.text:
        return Icons.title_rounded;
      case TrackType.audio:
        return Icons.audiotrack_rounded;
    }
  }

  Future<void> _showClipContextMenu(
    BuildContext context,
    Offset globalPos,
    TimelineClip clip,
  ) async {
    final ctrl = widget.controller;
    ctrl.selectClip(clip.id);

    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final selected = await showMenu<String>(
      context: context,
      color: CutFlowColors.bgElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: CutFlowColors.borderHighlight),
      ),
      position: RelativeRect.fromRect(
        globalPos & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: [
        const PopupMenuItem(
          value: 'copy',
          child: _MenuRow(icon: Icons.copy_rounded, label: 'Copiar', shortcut: 'Ctrl+C'),
        ),
        const PopupMenuItem(
          value: 'cut',
          child: _MenuRow(icon: Icons.content_cut_rounded, label: 'Recortar', shortcut: 'Ctrl+X'),
        ),
        if (ctrl.hasClipboard)
          const PopupMenuItem(
            value: 'paste',
            child: _MenuRow(icon: Icons.content_paste_rounded, label: 'Colar no Playhead', shortcut: 'Ctrl+V'),
          ),
        const PopupMenuItem(
          value: 'duplicate',
          child: _MenuRow(icon: Icons.control_point_duplicate_rounded, label: 'Duplicar', shortcut: 'Ctrl+D'),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'split',
          child: _MenuRow(icon: Icons.vertical_split_rounded, label: 'Dividir no Playhead', shortcut: 'S'),
        ),
        PopupMenuItem(
          value: 'mute',
          child: _MenuRow(
            icon: clip.isMuted ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            label: clip.isMuted ? 'Ativar Áudio' : 'Silenciar Clipe',
          ),
        ),
        if (clip.type == TrackType.video) ...[
          const PopupMenuItem(
            value: 'extract_audio',
            child: _MenuRow(icon: Icons.audiotrack_rounded, label: 'Extrair Áudio'),
          ),
          const PopupMenuItem(
            value: 'freeze',
            child: _MenuRow(icon: Icons.ac_unit_rounded, label: 'Congelar Quadro (2s)'),
          ),
        ],
        PopupMenuItem(
          value: 'reverse',
          child: _MenuRow(
            icon: Icons.replay_rounded,
            label: clip.isReversed ? 'Desativar Reverso' : 'Inverter (Reverso)',
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'delete',
          child: _MenuRow(
            icon: Icons.delete_outline_rounded,
            label: 'Excluir',
            shortcut: 'Del',
            danger: true,
          ),
        ),
        const PopupMenuItem(
          value: 'ripple_delete',
          child: _MenuRow(
            icon: Icons.delete_sweep_rounded,
            label: 'Excluir com Ripple (Fechar Espaço)',
            shortcut: 'Shift+Del',
            danger: true,
          ),
        ),
      ],
    );

    if (!context.mounted || selected == null) return;
    switch (selected) {
      case 'copy':
        ctrl.copySelectedClip();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('"${clip.name}" copiado.'), duration: const Duration(seconds: 1)),
        );
        break;
      case 'cut':
        ctrl.cutSelectedClip();
        break;
      case 'paste':
        ctrl.pasteClipAtPlayhead();
        break;
      case 'duplicate':
        ctrl.duplicateSelectedClip();
        break;
      case 'split':
        if (!ctrl.splitAtPlayhead()) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Posicione o playhead dentro do clipe para dividir.')),
          );
        }
        break;
      case 'mute':
        ctrl.toggleMuteSelectedClip();
        break;
      case 'extract_audio':
        ctrl.extractAudioFromSelectedVideo();
        break;
      case 'freeze':
        ctrl.freezeFrameAtPlayhead();
        break;
      case 'reverse':
        ctrl.toggleReverseSelectedClip();
        break;
      case 'delete':
        ctrl.deleteSelectedClip();
        break;
      case 'ripple_delete':
        ctrl.rippleDeleteSelectedClip();
        break;
    }
  }

  Future<void> _showTrackContextMenu(
    BuildContext context,
    Offset globalPos,
    TimelineTrack track,
    double clickedTime,
  ) async {
    final ctrl = widget.controller;
    ctrl.seek(clickedTime);

    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final selected = await showMenu<String>(
      context: context,
      color: CutFlowColors.bgElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: CutFlowColors.borderHighlight),
      ),
      position: RelativeRect.fromRect(
        globalPos & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: [
        if (ctrl.hasClipboard)
          const PopupMenuItem(
            value: 'paste',
            child: _MenuRow(icon: Icons.content_paste_rounded, label: 'Colar Aqui', shortcut: 'Ctrl+V'),
          ),
        const PopupMenuItem(
          value: 'add_text',
          child: _MenuRow(icon: Icons.title_rounded, label: 'Adicionar Texto Aqui'),
        ),
        const PopupMenuItem(
          value: 'add_marker',
          child: _MenuRow(icon: Icons.flag_rounded, label: 'Adicionar Marcador', shortcut: 'M'),
        ),
        const PopupMenuItem(
          value: 'close_gaps',
          child: _MenuRow(icon: Icons.compress_rounded, label: 'Remover Espaços Vazios da Pista'),
        ),
      ],
    );

    if (!context.mounted || selected == null) return;
    switch (selected) {
      case 'paste':
        ctrl.pasteClipAtPlayhead(targetTrackId: track.id);
        break;
      case 'add_text':
        ctrl.addTextClip(text: 'Novo Texto');
        break;
      case 'add_marker':
        ctrl.addMarkerAtPlayhead();
        break;
      case 'close_gaps':
        ctrl.closeTrackGaps(track.id);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final tracks = ctrl.project.tracks;
        final pps = ctrl.pixelsPerSecond;
        final totalSecs = (ctrl.project.totalDuration + 6.0).clamp(15.0, 600.0);
        final timelineWidth = totalSecs * pps;
        final headerWidth = widget.compact ? 74.0 : 124.0;
        final trackHeight = widget.compact ? 42.0 : 48.0;

        return Container(
          color: CutFlowColors.bgPanel,
          child: Column(
            children: [
              // Timeline quick action toolbar + Precision Time Scale selector
              _TimelineToolbar(controller: ctrl, compact: widget.compact),
              const Divider(height: 1),
              // Tracks + Ruler area
              Expanded(
                child: Row(
                  children: [
                    // Left Track Headers
                    SizedBox(
                      width: headerWidth,
                      child: Column(
                        children: [
                          Container(
                            height: 28,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: CutFlowColors.bgCanvas,
                              border: Border(
                                right: BorderSide(color: CutFlowColors.border),
                                bottom: BorderSide(color: CutFlowColors.border),
                              ),
                            ),
                            child: Text(
                              'ESCALA ${ctrl.timeScale.shortLabel.toUpperCase()}',
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: CutFlowColors.accent,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                          Expanded(
                            child: ListView.builder(
                              itemCount: tracks.length,
                              itemBuilder: (context, idx) {
                                final track = tracks[idx];
                                return Container(
                                  height: trackHeight,
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  decoration: const BoxDecoration(
                                    color: CutFlowColors.bgPanel,
                                    border: Border(
                                      right: BorderSide(color: CutFlowColors.border),
                                      bottom: BorderSide(color: CutFlowColors.border),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _trackIcon(track.type),
                                        size: 14,
                                        color: _trackColor(track.type),
                                      ),
                                      if (!widget.compact) ...[
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            track.name,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ] else
                                        const Spacer(),
                                      InkWell(
                                        onTap: () => ctrl.toggleTrackMute(track.id),
                                        child: Padding(
                                          padding: const EdgeInsets.all(3),
                                          child: Icon(
                                            track.isMuted
                                                ? Icons.volume_off_rounded
                                                : Icons.volume_up_rounded,
                                            size: 14,
                                            color: track.isMuted
                                                ? CutFlowColors.danger
                                                : CutFlowColors.textMuted,
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => ctrl.toggleTrackVisibility(track.id),
                                        child: Padding(
                                          padding: const EdgeInsets.all(3),
                                          child: Icon(
                                            track.isHidden
                                                ? Icons.visibility_off_rounded
                                                : Icons.visibility_rounded,
                                            size: 14,
                                            color: track.isHidden
                                                ? CutFlowColors.warning
                                                : CutFlowColors.textMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Scrollable Ruler + Track Lanes + Playhead (supports mouse wheel zoom & pan)
                    Expanded(
                      child: Listener(
                        onPointerSignal: (event) {
                          if (event is PointerScrollEvent) {
                            final isCtrl = HardwareKeyboard.instance.isControlPressed;
                            if (isCtrl) {
                              final factor = event.scrollDelta.dy < 0 ? 1.2 : 0.84;
                              ctrl.setTimelineZoom(ctrl.pixelsPerSecond * factor);
                            } else if (_hScroll.hasClients) {
                              final nextOffset = (_hScroll.offset + event.scrollDelta.dy)
                                  .clamp(0.0, _hScroll.position.maxScrollExtent);
                              _hScroll.jumpTo(nextOffset);
                            }
                          }
                        },
                        child: LayoutBuilder(
                          builder: (context, viewport) {
                            final effectiveWidth = timelineWidth > viewport.maxWidth
                                ? timelineWidth
                                : viewport.maxWidth;
                            final rulerSeconds = (effectiveWidth / pps).ceilToDouble();

                            return SingleChildScrollView(
                              controller: _hScroll,
                              scrollDirection: Axis.horizontal,
                              child: SizedBox(
                                width: effectiveWidth,
                                child: Stack(
                                  children: [
                                    Column(
                                      children: [
                                        // Scrubbable high-precision time ruler
                                        GestureDetector(
                                          onTapDown: (d) =>
                                              ctrl.seek(d.localPosition.dx / pps),
                                          onHorizontalDragUpdate: (d) =>
                                              ctrl.seek(d.localPosition.dx / pps),
                                          child: Container(
                                            height: 28,
                                            width: effectiveWidth,
                                            color: CutFlowColors.bgCanvas,
                                            child: Stack(
                                              children: [
                                                Positioned.fill(
                                                  child: CustomPaint(
                                                    painter: _RulerPainter(
                                                      totalSeconds: rulerSeconds,
                                                      pixelsPerSecond: pps,
                                                      scale: ctrl.timeScale,
                                                    ),
                                                  ),
                                                ),
                                                // Timeline Markers
                                                for (final m in ctrl.project.markers)
                                                  Positioned(
                                                    left: (m.time * pps).clamp(0.0, effectiveWidth - 16),
                                                    top: 2,
                                                    child: GestureDetector(
                                                      onTap: () => ctrl.seek(m.time),
                                                      onSecondaryTap: () => ctrl.removeMarker(m.id),
                                                      child: Tooltip(
                                                        message:
                                                            '${m.label} (${formatTimecode(m.time, scale: ctrl.timeScale)}) — Botão direito p/ remover',
                                                        child: Container(
                                                          padding: const EdgeInsets.symmetric(
                                                            horizontal: 4,
                                                            vertical: 1,
                                                          ),
                                                          decoration: BoxDecoration(
                                                            color: CutFlowColors.warning,
                                                            borderRadius: BorderRadius.circular(4),
                                                          ),
                                                          child: Text(
                                                            m.label,
                                                            style: const TextStyle(
                                                              fontSize: 8.5,
                                                              fontWeight: FontWeight.w800,
                                                              color: Colors.black,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        // Track Lanes
                                        Expanded(
                                          child: ListView.builder(
                                            itemCount: tracks.length,
                                            itemBuilder: (context, idx) {
                                              final track = tracks[idx];
                                              return GestureDetector(
                                                behavior: HitTestBehavior.translucent,
                                                onSecondaryTapDown: (d) => _showTrackContextMenu(
                                                  context,
                                                  d.globalPosition,
                                                  track,
                                                  d.localPosition.dx / pps,
                                                ),
                                                child: Container(
                                                  height: trackHeight,
                                                  width: effectiveWidth,
                                                  decoration: BoxDecoration(
                                                    color: track.isHidden
                                                        ? CutFlowColors.bgCanvas.withValues(alpha: 0.4)
                                                        : (idx.isEven
                                                            ? CutFlowColors.bgCanvas.withValues(alpha: 0.92)
                                                            : CutFlowColors.bgPanel.withValues(alpha: 0.65)),
                                                    border: const Border(
                                                      bottom: BorderSide(color: CutFlowColors.border),
                                                    ),
                                                  ),
                                                  child: Stack(
                                                    children: [
                                                      for (final clip in track.clips)
                                                        _TimelineClipTile(
                                                          clip: clip,
                                                          pixelsPerSecond: pps,
                                                          trackHeight: trackHeight,
                                                          baseColor: _trackColor(track.type),
                                                          isSelected: ctrl.selectedClipId == clip.id,
                                                          onSelect: () => ctrl.selectClip(clip.id),
                                                          onContextMenu: (pos) =>
                                                              _showClipContextMenu(context, pos, clip),
                                                          onMoveDelta: (dx) => ctrl.moveClip(
                                                            clip.id,
                                                            dx / pps,
                                                          ),
                                                          onTrimStartDelta: (dx) => ctrl.trimClipStart(
                                                            clip.id,
                                                            dx / pps,
                                                          ),
                                                          onTrimEndDelta: (dx) => ctrl.trimClipEnd(
                                                            clip.id,
                                                            dx / pps,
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

                                    // Glowing Cyan Playhead line
                                    Positioned(
                                      left: (ctrl.playhead * pps).clamp(0.0, effectiveWidth - 2),
                                      top: 0,
                                      bottom: 0,
                                      child: IgnorePointer(
                                        child: Column(
                                          children: [
                                            Container(
                                              width: 12,
                                              height: 12,
                                              transform: Matrix4.translationValues(-5, 0, 0),
                                              decoration: BoxDecoration(
                                                color: CutFlowColors.accent,
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: CutFlowColors.accent.withValues(alpha: 0.65),
                                                    blurRadius: 8,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Expanded(
                                              child: Container(
                                                width: 2,
                                                color: CutFlowColors.accent,
                                              ),
                                            ),
                                          ],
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

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    this.shortcut,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final String? shortcut;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? CutFlowColors.danger : CutFlowColors.textPrimary;
    return Row(
      children: [
        Icon(icon, size: 16, color: danger ? CutFlowColors.danger : CutFlowColors.accent),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label, style: TextStyle(fontSize: 12.5, color: fg)),
        ),
        if (shortcut != null) ...[
          const SizedBox(width: 12),
          Text(
            shortcut!,
            style: const TextStyle(
              fontSize: 10.5,
              fontFamily: 'monospace',
              color: CutFlowColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class _TimelineToolbar extends StatelessWidget {
  const _TimelineToolbar({
    required this.controller,
    required this.compact,
  });

  final EditorController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final hasSelection = controller.selectedClip != null;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      color: CutFlowColors.bgPanel,
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ToolChip(
                    icon: Icons.content_cut_rounded,
                    label: compact ? '' : 'Cortar (S)',
                    tooltip: 'Dividir clipe no playhead',
                    onTap: () {
                      final ok = controller.splitAtPlayhead();
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Posicione o playhead no meio de um clipe para cortar.'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 5),
                  _ToolChip(
                    icon: Icons.copy_rounded,
                    label: compact ? '' : 'Copiar',
                    tooltip: 'Copiar clipe (Ctrl+C)',
                    enabled: hasSelection,
                    onTap: controller.copySelectedClip,
                  ),
                  const SizedBox(width: 5),
                  _ToolChip(
                    icon: Icons.content_paste_rounded,
                    label: compact ? '' : 'Colar',
                    tooltip: 'Colar no playhead (Ctrl+V)',
                    enabled: controller.hasClipboard,
                    onTap: controller.pasteClipAtPlayhead,
                  ),
                  const SizedBox(width: 5),
                  _ToolChip(
                    icon: Icons.control_point_duplicate_rounded,
                    label: compact ? '' : 'Duplicar',
                    tooltip: 'Duplicar clipe (Ctrl+D)',
                    enabled: hasSelection,
                    onTap: controller.duplicateSelectedClip,
                  ),
                  const SizedBox(width: 5),
                  _ToolChip(
                    icon: Icons.delete_outline_rounded,
                    label: compact ? '' : 'Excluir',
                    tooltip: 'Remover clipe (Del)',
                    enabled: hasSelection,
                    danger: true,
                    onTap: controller.deleteSelectedClip,
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Desfazer (Ctrl+Z)',
                    iconSize: 17,
                    visualDensity: VisualDensity.compact,
                    onPressed: controller.canUndo ? controller.undo : null,
                    icon: const Icon(Icons.undo_rounded),
                  ),
                  IconButton(
                    tooltip: 'Refazer (Ctrl+Y)',
                    iconSize: 17,
                    visualDensity: VisualDensity.compact,
                    onPressed: controller.canRedo ? controller.redo : null,
                    icon: const Icon(Icons.redo_rounded),
                  ),
                  const SizedBox(width: 4),
                  _ToolChip(
                    icon: Icons.adjust_rounded,
                    label: compact ? '' : 'Ímã',
                    tooltip: controller.magneticSnap
                        ? 'Snap Magnético ativado'
                        : 'Snap Magnético desativado',
                    active: controller.magneticSnap,
                    onTap: controller.toggleMagneticSnap,
                  ),
                  const SizedBox(width: 5),
                  _ToolChip(
                    icon: Icons.flag_rounded,
                    label: compact ? '' : 'Marcador',
                    tooltip: 'Adicionar marcador na régua (M)',
                    onTap: controller.addMarkerAtPlayhead,
                  ),
                  const SizedBox(width: 5),
                  PopupMenuButton<TrackType>(
                    tooltip: 'Adicionar nova pista',
                    onSelected: controller.addTrack,
                    itemBuilder: (_) => TrackType.values
                        .map((t) => PopupMenuItem(value: t, child: Text('+ Pista de ${t.label}')))
                        .toList(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: CutFlowColors.bgElevated,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: CutFlowColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_rounded, size: 14, color: CutFlowColors.accent),
                          if (!compact) ...[
                            const SizedBox(width: 4),
                            const Text(
                              'Pista',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Precision Time Scale Selector (1s, 0.1s, 0.01s, 1ms)
                  PopupMenuButton<TimeScaleUnit>(
                    tooltip: 'Precisão da régua (Segundos, Décimos, Milésimos)',
                    onSelected: controller.setTimeScale,
                    itemBuilder: (_) => TimeScaleUnit.values
                        .map(
                          (u) => PopupMenuItem(
                            value: u,
                            child: Row(
                              children: [
                                Icon(
                                  controller.timeScale == u
                                      ? Icons.check_circle_rounded
                                      : Icons.schedule_rounded,
                                  size: 15,
                                  color: controller.timeScale == u
                                      ? CutFlowColors.accent
                                      : CutFlowColors.textMuted,
                                ),
                                const SizedBox(width: 8),
                                Text(u.label, style: const TextStyle(fontSize: 12.5)),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: CutFlowColors.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: CutFlowColors.accent.withValues(alpha: 0.45)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.straighten_rounded, size: 13, color: CutFlowColors.accent),
                          const SizedBox(width: 4),
                          Text(
                            controller.timeScale.shortLabel,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: CutFlowColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.zoom_out_rounded, size: 15, color: CutFlowColors.textMuted),
          SizedBox(
            width: compact ? 64 : 110,
            child: Slider(
              value: controller.pixelsPerSecond.clamp(24.0, 1400.0),
              min: 24,
              max: 1400,
              onChanged: controller.setTimelineZoom,
            ),
          ),
          const Icon(Icons.zoom_in_rounded, size: 15, color: CutFlowColors.textMuted),
        ],
      ),
    );
  }
}

class _ToolChip extends StatelessWidget {
  const _ToolChip({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.enabled = true,
    this.danger = false,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;
  final bool enabled;
  final bool danger;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? CutFlowColors.textMuted
        : danger
            ? CutFlowColors.danger
            : active
                ? CutFlowColors.accent
                : CutFlowColors.textPrimary;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: active
                ? CutFlowColors.accent.withValues(alpha: 0.16)
                : CutFlowColors.bgElevated.withValues(alpha: enabled ? 1 : 0.4),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: active ? CutFlowColors.accent : CutFlowColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fg),
              if (label.isNotEmpty) ...[
                const SizedBox(width: 5),
                Text(label, style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w600)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TimelineClipTile extends StatelessWidget {
  const _TimelineClipTile({
    required this.clip,
    required this.pixelsPerSecond,
    required this.trackHeight,
    required this.baseColor,
    required this.isSelected,
    required this.onSelect,
    required this.onContextMenu,
    required this.onMoveDelta,
    required this.onTrimStartDelta,
    required this.onTrimEndDelta,
  });

  final TimelineClip clip;
  final double pixelsPerSecond;
  final double trackHeight;
  final Color baseColor;
  final bool isSelected;
  final VoidCallback onSelect;
  final ValueChanged<Offset> onContextMenu;
  final ValueChanged<double> onMoveDelta;
  final ValueChanged<double> onTrimStartDelta;
  final ValueChanged<double> onTrimEndDelta;

  @override
  Widget build(BuildContext context) {
    final left = clip.startTime * pixelsPerSecond;
    final width = (clip.duration * pixelsPerSecond).clamp(26.0, 200000.0);

    return Positioned(
      left: left,
      top: 4,
      width: width,
      height: trackHeight - 8,
      child: GestureDetector(
        onTap: onSelect,
        onSecondaryTapDown: (d) => onContextMenu(d.globalPosition),
        onLongPressStart: (d) => onContextMenu(d.globalPosition),
        onHorizontalDragUpdate: (d) {
          onSelect();
          onMoveDelta(d.delta.dx);
        },
        child: Container(
          decoration: BoxDecoration(
            color: baseColor.withValues(alpha: isSelected ? 0.94 : 0.74),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: isSelected ? Colors.white : baseColor.withValues(alpha: 0.9),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              // Left Trim Handle
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (d) {
                  onSelect();
                  onTrimStartDelta(d.delta.dx);
                },
                child: Container(
                  width: 10,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.9)
                        : Colors.black.withValues(alpha: 0.25),
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(5),
                    ),
                  ),
                  child: const Center(
                    child: Icon(Icons.drag_indicator, size: 9, color: Colors.black54),
                  ),
                ),
              ),
              // Clip Body (Waveform + Keyframes)
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (clip.type == TrackType.audio || clip.waveform.isNotEmpty)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _WaveformPainter(
                            peaks: clip.waveform.isNotEmpty
                                ? clip.waveform
                                : generateDemoWaveform(clip.id.hashCode, bars: 36),
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            clip.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          if (width > 70)
                            Text(
                              '${clip.duration.toStringAsFixed(2)}s'
                              '${clip.speed != 1.0 ? ' • ${clip.speed.toStringAsFixed(1)}x' : ''}'
                              '${clip.isReversed ? ' • Rev' : ''}'
                              '${clip.keyframes.isNotEmpty ? ' • ◆${clip.keyframes.length}' : ''}'
                              '${clip.isMuted ? ' • Mudo' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9.5,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Keyframe Diamond Markers
                    for (final kf in clip.keyframes)
                      Positioned(
                        left: ((kf.time / (clip.duration > 0 ? clip.duration : 1))
                                .clamp(0.0, 1.0) *
                            (width - 24).clamp(4.0, 200000.0)),
                        bottom: 2,
                        child: Transform.rotate(
                          angle: 0.785398,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: CutFlowColors.warning,
                              border: Border.all(color: Colors.black, width: 0.8),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Right Trim Handle
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (d) {
                  onSelect();
                  onTrimEndDelta(d.delta.dx);
                },
                child: Container(
                  width: 10,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.9)
                        : Colors.black.withValues(alpha: 0.25),
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(5),
                    ),
                  ),
                  child: const Center(
                    child: Icon(Icons.drag_indicator, size: 9, color: Colors.black54),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  const _RulerPainter({
    required this.totalSeconds,
    required this.pixelsPerSecond,
    required this.scale,
  });

  final double totalSeconds;
  final double pixelsPerSecond;
  final TimeScaleUnit scale;

  @override
  void paint(Canvas canvas, Size size) {
    final majorPaint = Paint()
      ..color = CutFlowColors.borderHighlight
      ..strokeWidth = 1;
    final minorPaint = Paint()
      ..color = CutFlowColors.border.withValues(alpha: 0.6)
      ..strokeWidth = 0.8;

    // Choose readable major/minor step based on pixelsPerSecond and selected scale
    double majorStep;
    int subdivisions;
    if (pixelsPerSecond >= 900) {
      majorStep = 0.05; // 50ms major, 10ms minor
      subdivisions = 5;
    } else if (pixelsPerSecond >= 450) {
      majorStep = 0.1; // 100ms major, 20ms minor
      subdivisions = 5;
    } else if (pixelsPerSecond >= 160) {
      majorStep = 0.5; // 0.5s major, 0.1s minor
      subdivisions = 5;
    } else if (pixelsPerSecond >= 42) {
      majorStep = 1.0; // 1s major, 0.5s minor
      subdivisions = 2;
    } else {
      majorStep = 2.0;
      subdivisions = 2;
    }

    final minorStep = majorStep / subdivisions;
    final maxSteps = (totalSeconds / minorStep).ceil();

    for (int i = 0; i <= maxSteps; i++) {
      final t = i * minorStep;
      final x = t * pixelsPerSecond;
      if (x > size.width) break;

      final isMajor = i % subdivisions == 0;
      canvas.drawLine(
        Offset(x, size.height - (isMajor ? 11 : 5)),
        Offset(x, size.height),
        isMajor ? majorPaint : minorPaint,
      );

      if (isMajor) {
        final String label;
        if (scale == TimeScaleUnit.milliseconds || majorStep < 0.1) {
          label = '${(t * 1000).round()}ms';
        } else if (scale == TimeScaleUnit.hundredths) {
          label = '${t.toStringAsFixed(2)}s';
        } else if (scale == TimeScaleUnit.tenths || majorStep < 1.0) {
          label = '${t.toStringAsFixed(1)}s';
        } else {
          label = '${t.round()}s';
        }

        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              color: CutFlowColors.textMuted,
              fontSize: 9.5,
              fontFamily: 'monospace',
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x + 3, 4));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RulerPainter oldDelegate) =>
      oldDelegate.totalSeconds != totalSeconds ||
      oldDelegate.pixelsPerSecond != pixelsPerSecond ||
      oldDelegate.scale != scale;
}

class _WaveformPainter extends CustomPainter {
  const _WaveformPainter({required this.peaks, required this.color});
  final List<double> peaks;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (peaks.isEmpty || size.width <= 0 || size.height <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final step = size.width / peaks.length;
    final midY = size.height / 2;
    for (int i = 0; i < peaks.length; i++) {
      final x = i * step + step / 2;
      final barH = (peaks[i].clamp(0.1, 1.0) * size.height * 0.72) / 2;
      canvas.drawLine(Offset(x, midY - barH), Offset(x, midY + barH), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) =>
      oldDelegate.peaks != peaks || oldDelegate.color != color;
}
