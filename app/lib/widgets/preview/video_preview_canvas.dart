import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../models/editor_models.dart';
import '../../state/editor_controller.dart';
import '../common/media_thumb_image.dart';

IconData resolveStickerIcon(String? key) {
  switch (key) {
    case 'bolt':
      return Icons.bolt_rounded;
    case 'star':
      return Icons.star_rounded;
    case 'heart':
      return Icons.favorite_rounded;
    case 'fire':
      return Icons.local_fire_department_rounded;
    case 'music':
      return Icons.music_note_rounded;
    case 'verified':
      return Icons.verified_rounded;
    case 'sparkle':
      return Icons.auto_awesome_rounded;
    case 'camera':
      return Icons.videocam_rounded;
    default:
      return Icons.auto_awesome_rounded;
  }
}

class VideoPreviewCanvas extends StatefulWidget {
  const VideoPreviewCanvas({
    super.key,
    required this.controller,
    this.compact = false,
  });

  final EditorController controller;
  final bool compact;

  @override
  State<VideoPreviewCanvas> createState() => _VideoPreviewCanvasState();
}

class _VideoPreviewCanvasState extends State<VideoPreviewCanvas> {
  bool _showGuides = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final compact = widget.compact;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final project = controller.project;
        final videoClips = controller.activeClipsOfType(TrackType.video);
        final imageClips = controller.activeClipsOfType(TrackType.image);
        final textClips = controller.activeClipsOfType(TrackType.text);
        final activeVideo = videoClips.isNotEmpty ? videoClips.last : null;

        return Column(
          children: [
            Expanded(
              child: CustomPaint(
                painter: _StudioDotGridPainter(),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(compact ? 10 : 18),
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: project.aspectRatio.ratio,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF04060A),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: CutFlowColors.borderHighlight.withValues(alpha: 0.75),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: CutFlowColors.accentPrimary.withValues(alpha: 0.12),
                                  blurRadius: 34,
                                  spreadRadius: 1,
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  blurRadius: 28,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                // 1. Active video layer
                                if (activeVideo != null)
                                  _VideoClipStage(
                                    clip: activeVideo,
                                    playhead: controller.playhead,
                                  )
                                else
                                  const _EmptyStagePlaceholder(),

                                // 2. Image / Sticker overlays (draggable)
                                for (final overlay in imageClips)
                                  _DraggableOverlayLayer(
                                    clip: overlay,
                                    canvasSize: constraints.biggest,
                                    isSelected: controller.selectedClipId == overlay.id,
                                    onSelect: () => controller.selectClip(overlay.id),
                                    onDragDelta: (dx, dy) {
                                      controller.updateClipById(
                                        overlay.id,
                                        (c) => c.copyWith(
                                          posX: (c.posX + dx).clamp(0.05, 0.95),
                                          posY: (c.posY + dy).clamp(0.05, 0.95),
                                        ),
                                        recordHistory: false,
                                      );
                                    },
                                    child: _StickerOverlayWidget(clip: overlay),
                                  ),

                                // 3. Text / Subtitle overlays (draggable + animated)
                                for (final txt in textClips)
                                  _DraggableOverlayLayer(
                                    clip: txt,
                                    canvasSize: constraints.biggest,
                                    isSelected: controller.selectedClipId == txt.id,
                                    onSelect: () => controller.selectClip(txt.id),
                                    onDragDelta: (dx, dy) {
                                      controller.updateClipById(
                                        txt.id,
                                        (c) => c.copyWith(
                                          posX: (c.posX + dx).clamp(0.05, 0.95),
                                          posY: (c.posY + dy).clamp(0.05, 0.95),
                                        ),
                                        recordHistory: false,
                                      );
                                    },
                                    child: _AnimatedTextOverlay(
                                      clip: txt,
                                      playhead: controller.playhead,
                                      canvasHeight: constraints.maxHeight,
                                    ),
                                  ),

                                // Optional Rule-of-Thirds Safe Guide Overlay
                                if (_showGuides)
                                  IgnorePointer(
                                    child: CustomPaint(painter: _RuleOfThirdsPainter()),
                                  ),

                                // Aspect ratio glass badge
                                Positioned(
                                  top: 10,
                                  left: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.58),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: CutFlowColors.accent.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: controller.isPlaying
                                                ? CutFlowColors.success
                                                : CutFlowColors.accent,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          project.aspectRatio.code,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: CutFlowColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Modern Floating Transport Controls Bar
            _TransportBar(
              controller: controller,
              compact: compact,
              showGuides: _showGuides,
              onToggleGuides: () => setState(() => _showGuides = !_showGuides),
            ),
          ],
        );
      },
    );
  }
}

class _VideoClipStage extends StatelessWidget {
  const _VideoClipStage({
    required this.clip,
    required this.playhead,
  });

  final TimelineClip clip;
  final double playhead;

  @override
  Widget build(BuildContext context) {
    final elapsed = (playhead - clip.startTime).clamp(0.0, clip.duration);
    final remaining = (clip.endTime - playhead).clamp(0.0, clip.duration);
    final transDur = math.min(clip.duration / 2, clip.transitionDuration);

    double transOpacity = 1.0;
    double transScale = 1.0;
    Offset transOffset = Offset.zero;

    if (clip.transitionIn != TransitionType.none &&
        transDur > 0 &&
        elapsed < transDur) {
      final t = (elapsed / transDur).clamp(0.0, 1.0);
      switch (clip.transitionIn) {
        case TransitionType.crossfade:
        case TransitionType.fadeBlack:
          transOpacity = t;
          break;
        case TransitionType.slideLeft:
          transOffset = Offset((1.0 - t) * 0.25, 0);
          transOpacity = 0.4 + 0.6 * t;
          break;
        case TransitionType.zoomIn:
          transScale = 0.8 + 0.2 * t;
          transOpacity = t;
          break;
        case TransitionType.none:
          break;
      }
    } else if (clip.transitionOut != TransitionType.none &&
        transDur > 0 &&
        remaining < transDur) {
      final t = (remaining / transDur).clamp(0.0, 1.0);
      transOpacity = t;
    }

    final baseColor = parseHexColor(clip.demoColor, fallback: CutFlowColors.trackVideo);
    final hsl = HSLColor.fromColor(baseColor);
    final secondaryColor = hsl
        .withHue((hsl.hue + 38) % 360)
        .withLightness((hsl.lightness * 0.65).clamp(0.1, 0.7))
        .toColor();

    final progress = clip.duration > 0 ? (elapsed / clip.duration) : 0.0;
    final matrix = clip.colorAdjustments.buildColorMatrix(clip.filterPreset);
    final sampled = clip.sampleTransformAt(elapsed);

    Widget visual = ColorFiltered(
      colorFilter: ColorFilter.matrix(matrix),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-1.0 + progress * 0.8, -1.0),
            end: Alignment(1.0, 1.0 - progress * 0.6),
            colors: [baseColor, secondaryColor, const Color(0xFF0A0D16)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (clip.thumbnailUrl != null && clip.thumbnailUrl!.isNotEmpty)
              buildMediaImage(clip.thumbnailUrl!, fit: BoxFit.contain),
            // Subtle animated motion circles so playback feels alive
            if (clip.thumbnailUrl == null || clip.thumbnailUrl!.isEmpty) ...[
              Positioned(
                left: 20 + progress * 90,
                top: 18 + math.sin(progress * math.pi * 2) * 18,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Positioned(
                right: 24 + (1 - progress) * 70,
                bottom: 24,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.16),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      clip.localPath != null
                          ? Icons.movie_creation_rounded
                          : Icons.smart_display_rounded,
                      color: Colors.white.withValues(alpha: 0.65),
                      size: 38,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      clip.name,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${clip.speed.toStringAsFixed(2)}x • ${clip.filterPreset.label}'
                      '${clip.chromaKeyEnabled ? ' • Chroma Key' : ''}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );

    // Apply Mask Shape
    switch (clip.maskShape) {
      case MaskShape.circle:
        visual = ClipOval(child: visual);
        break;
      case MaskShape.rounded:
        visual = ClipRRect(borderRadius: BorderRadius.circular(28), child: visual);
        break;
      case MaskShape.splitLeft:
        visual = ClipRect(
          child: Align(alignment: Alignment.centerLeft, widthFactor: 0.5, child: visual),
        );
        break;
      case MaskShape.splitRight:
        visual = ClipRect(
          child: Align(alignment: Alignment.centerRight, widthFactor: 0.5, child: visual),
        );
        break;
      case MaskShape.none:
        break;
    }

    visual = Transform.rotate(
      angle: sampled.rotation * math.pi / 180,
      child: Transform.flip(
        flipX: clip.flipHorizontal,
        flipY: clip.flipVertical,
        child: Transform.scale(
          scale: sampled.scale * transScale,
          child: visual,
        ),
      ),
    );

    return FractionalTranslation(
      translation: transOffset,
      child: Opacity(
        opacity: (sampled.opacity * transOpacity).clamp(0.0, 1.0),
        child: visual,
      ),
    );
  }
}

class _EmptyStagePlaceholder extends StatelessWidget {
  const _EmptyStagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF06080D),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.movie_filter_outlined, size: 36, color: CutFlowColors.textMuted),
            SizedBox(height: 8),
            Text(
              'Adicione mídia na timeline',
              style: TextStyle(color: CutFlowColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraggableOverlayLayer extends StatelessWidget {
  const _DraggableOverlayLayer({
    required this.clip,
    required this.canvasSize,
    required this.isSelected,
    required this.onSelect,
    required this.onDragDelta,
    required this.child,
  });

  final TimelineClip clip;
  final Size canvasSize;
  final bool isSelected;
  final VoidCallback onSelect;
  final void Function(double dxNorm, double dyNorm) onDragDelta;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final left = clip.posX * canvasSize.width;
    final top = clip.posY * canvasSize.height;

    return Positioned(
      left: left,
      top: top,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: GestureDetector(
          onTap: onSelect,
          onPanUpdate: (details) {
            if (canvasSize.width <= 0 || canvasSize.height <= 0) return;
            onSelect();
            onDragDelta(
              details.delta.dx / canvasSize.width,
              details.delta.dy / canvasSize.height,
            );
          },
          child: Container(
            decoration: isSelected
                ? BoxDecoration(
                    border: Border.all(color: CutFlowColors.accent, width: 1.5),
                    borderRadius: BorderRadius.circular(8),
                  )
                : null,
            padding: const EdgeInsets.all(2),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _StickerOverlayWidget extends StatelessWidget {
  const _StickerOverlayWidget({required this.clip});
  final TimelineClip clip;

  @override
  Widget build(BuildContext context) {
    final imageSrc = clip.thumbnailUrl ?? clip.localPath;
    if (clip.stickerIcon == null && imageSrc != null && imageSrc.isNotEmpty) {
      return Opacity(
        opacity: clip.opacity.clamp(0.0, 1.0),
        child: Transform.scale(
          scale: clip.scale,
          child: SizedBox(
            width: 160,
            height: 120,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: buildMediaImage(imageSrc, fit: BoxFit.contain),
            ),
          ),
        ),
      );
    }

    final color = parseHexColor(clip.demoColor, fallback: CutFlowColors.warning);
    return Opacity(
      opacity: clip.opacity.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: clip.scale,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(resolveStickerIcon(clip.stickerIcon), color: color, size: 18),
              const SizedBox(width: 4),
              Text(
                clip.name,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedTextOverlay extends StatelessWidget {
  const _AnimatedTextOverlay({
    required this.clip,
    required this.playhead,
    required this.canvasHeight,
  });

  final TimelineClip clip;
  final double playhead;
  final double canvasHeight;

  @override
  Widget build(BuildContext context) {
    final elapsed = (playhead - clip.startTime).clamp(0.0, clip.duration);
    final animProgress = (elapsed / 0.45).clamp(0.0, 1.0);

    double opacity = clip.opacity;
    double scale = clip.scale;
    double offsetY = 0;
    String displayText = clip.text;

    switch (clip.textAnimation) {
      case TextAnimationType.fade:
        opacity *= animProgress;
        break;
      case TextAnimationType.slideUp:
        opacity *= animProgress;
        offsetY = (1.0 - animProgress) * 18;
        break;
      case TextAnimationType.pop:
        scale *= 0.65 + 0.35 * Curves.elasticOut.transform(animProgress);
        break;
      case TextAnimationType.typewriter:
        final chars = (clip.text.length * (elapsed / math.max(0.8, clip.duration * 0.6)))
            .clamp(1, clip.text.length)
            .round();
        displayText = clip.text.substring(0, chars);
        break;
      case TextAnimationType.none:
        break;
    }

    final scaledFont = (clip.fontSize * (canvasHeight / 420)).clamp(11.0, 44.0);
    final bg = parseHexColor(clip.backgroundColor, fallback: Colors.transparent);

    final textAlign = clip.textAlign == 'left'
        ? TextAlign.left
        : clip.textAlign == 'right'
            ? TextAlign.right
            : TextAlign.center;

    return Transform.translate(
      offset: Offset(0, offsetY),
      child: Transform.scale(
        scale: scale,
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: bg == Colors.transparent ? Colors.transparent : bg.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(8),
              border: clip.textStroke
                  ? Border.all(color: Colors.white.withValues(alpha: 0.75), width: 1.5)
                  : null,
            ),
            child: Text(
              displayText,
              textAlign: textAlign,
              style: TextStyle(
                color: parseHexColor(clip.textColor, fallback: Colors.white),
                fontSize: scaledFont,
                fontWeight: clip.fontBold ? FontWeight.w800 : FontWeight.w400,
                fontStyle: clip.fontItalic ? FontStyle.italic : FontStyle.normal,
                letterSpacing: clip.letterSpacing,
                shadows: clip.textStroke
                    ? const [
                        Shadow(color: Colors.black, blurRadius: 2, offset: Offset(-1.5, -1.5)),
                        Shadow(color: Colors.black, blurRadius: 2, offset: Offset(1.5, -1.5)),
                        Shadow(color: Colors.black, blurRadius: 2, offset: Offset(1.5, 1.5)),
                        Shadow(color: Colors.black, blurRadius: 2, offset: Offset(-1.5, 1.5)),
                      ]
                    : const [
                        Shadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 2)),
                      ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TransportBar extends StatelessWidget {
  const _TransportBar({
    required this.controller,
    required this.compact,
    required this.showGuides,
    required this.onToggleGuides,
  });

  final EditorController controller;
  final bool compact;
  final bool showGuides;
  final VoidCallback onToggleGuides;

  @override
  Widget build(BuildContext context) {
    final total = controller.project.totalDuration;
    return Container(
      height: compact ? 44 : 52,
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 14),
      decoration: const BoxDecoration(
        color: CutFlowColors.bgPanel,
        border: Border(top: BorderSide(color: CutFlowColors.border)),
      ),
      child: Row(
        children: [
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: CutFlowColors.bgCanvas,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: CutFlowColors.border),
              ),
              child: Text(
                compact
                    ? formatTimecode(controller.playhead, scale: controller.timeScale)
                    : '${formatTimecode(controller.playhead, scale: controller.timeScale)}  /  ${formatTimecode(total, scale: controller.timeScale)}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: CutFlowColors.accent,
                ),
              ),
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Início',
            iconSize: compact ? 18 : 20,
            visualDensity: VisualDensity.compact,
            onPressed: () => controller.seek(0),
            icon: const Icon(Icons.skip_previous_rounded),
          ),
          if (!compact)
            IconButton(
              tooltip: 'Voltar ${controller.timeScale.shortLabel} (←)',
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              onPressed: () => controller.stepPlayhead(-1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
          const SizedBox(width: 4),
          InkWell(
            onTap: controller.togglePlayPause,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              width: compact ? 32 : 36,
              height: compact ? 32 : 36,
              decoration: BoxDecoration(
                gradient: CutFlowColors.brandGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: CutFlowColors.accent.withValues(alpha: 0.35),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Icon(
                controller.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                color: Colors.white,
                size: compact ? 20 : 22,
              ),
            ),
          ),
          const SizedBox(width: 4),
          if (!compact)
            IconButton(
              tooltip: 'Avançar ${controller.timeScale.shortLabel} (→)',
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              onPressed: () => controller.stepPlayhead(1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          IconButton(
            tooltip: 'Avançar 1s',
            iconSize: compact ? 18 : 20,
            visualDensity: VisualDensity.compact,
            onPressed: () => controller.seek(controller.playhead + 1.0),
            icon: const Icon(Icons.forward_5_rounded),
          ),
          const Spacer(),
          if (!compact) ...[
            IconButton(
              tooltip: showGuides ? 'Ocultar Grade (Terços)' : 'Mostrar Grade (Terços)',
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              color: showGuides ? CutFlowColors.accent : CutFlowColors.textMuted,
              onPressed: onToggleGuides,
              icon: const Icon(Icons.grid_3x3_rounded),
            ),
            const SizedBox(width: 6),
          ],
          PopupMenuButton<AspectRatioPreset>(
            tooltip: 'Proporção do vídeo',
            onSelected: controller.setAspectRatio,
            itemBuilder: (_) => AspectRatioPreset.values
                .map(
                  (p) => PopupMenuItem(
                    value: p,
                    child: Text('${p.code} — ${p.label}'),
                  ),
                )
                .toList(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: CutFlowColors.bgElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: CutFlowColors.borderHighlight),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.aspect_ratio_rounded, size: 14, color: CutFlowColors.accent),
                  const SizedBox(width: 5),
                  Text(
                    controller.project.aspectRatio.code,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioDotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF070A10);
    canvas.drawRect(Offset.zero & size, bg);

    final dot = Paint()..color = const Color(0xFF1A2233);
    const spacing = 22.0;
    for (double x = 11; x < size.width; x += spacing) {
      for (double y = 11; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.0, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RuleOfThirdsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 0.8;
    canvas.drawLine(Offset(size.width / 3, 0), Offset(size.width / 3, size.height), p);
    canvas.drawLine(Offset(size.width * 2 / 3, 0), Offset(size.width * 2 / 3, size.height), p);
    canvas.drawLine(Offset(0, size.height / 3), Offset(size.width, size.height / 3), p);
    canvas.drawLine(Offset(0, size.height * 2 / 3), Offset(size.width, size.height * 2 / 3), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
