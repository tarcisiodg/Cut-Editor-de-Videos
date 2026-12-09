import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../models/editor_models.dart';
import '../../services/render_api_client.dart';
import '../../state/editor_controller.dart';

class InspectorPanel extends StatefulWidget {
  const InspectorPanel({
    super.key,
    required this.controller,
    this.initialTab = 0,
  });

  final EditorController controller;
  final int initialTab;

  @override
  State<InspectorPanel> createState() => _InspectorPanelState();
}

class _InspectorPanelState extends State<InspectorPanel>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final clip = widget.controller.selectedClip;
        return Container(
          color: CutFlowColors.bgPanel,
          child: Column(
            children: [
              // Modern Studio Header
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: CutFlowColors.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.tune_rounded, size: 15, color: CutFlowColors.accent),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            clip == null ? 'Inspetor' : clip.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            clip == null
                                ? 'Configurações do projeto'
                                : '${clip.type.label} • ${clip.duration.toStringAsFixed(1)}s',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: CutFlowColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Modern 4-segment pill switcher (never clips labels)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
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
                      const items = [
                        (Icons.tune_rounded, 'Básico'),
                        (Icons.palette_rounded, 'Cor'),
                        (Icons.title_rounded, 'Texto'),
                        (Icons.auto_awesome_motion_rounded, 'Trans.'),
                      ];
                      return Row(
                        children: [
                          for (int i = 0; i < items.length; i++)
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _tabController.animateTo(i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(vertical: 6),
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
                                        items[i].$1,
                                        size: 13,
                                        color: _tabController.index == i
                                            ? CutFlowColors.accent
                                            : CutFlowColors.textMuted,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        items[i].$2,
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
                child: clip == null
                    ? _ProjectOverviewInspector(controller: widget.controller)
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _BasicTab(controller: widget.controller, clip: clip),
                          _ColorTab(controller: widget.controller, clip: clip),
                          _TextTab(controller: widget.controller, clip: clip),
                          _TransitionTab(controller: widget.controller, clip: clip),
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

class _ProjectOverviewInspector extends StatelessWidget {
  const _ProjectOverviewInspector({required this.controller});
  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final proj = controller.project;
    final clipCount = proj.tracks.fold<int>(0, (sum, t) => sum + t.clips.length);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: CutFlowColors.bgCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CutFlowColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PROPORÇÃO DO CANVAS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: CutFlowColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: AspectRatioPreset.values.map((p) {
                  final active = proj.aspectRatio == p;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: InkWell(
                        onTap: () => controller.setAspectRatio(p),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: active
                                ? CutFlowColors.accentPrimary.withValues(alpha: 0.22)
                                : CutFlowColors.bgCanvas,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: active ? CutFlowColors.accent : CutFlowColors.border,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              p.code,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: active ? CutFlowColors.accent : CutFlowColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: CutFlowColors.bgCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CutFlowColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'RESUMO DA TIMELINE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: CutFlowColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _StatPill(label: 'Duração', value: '${proj.totalDuration.toStringAsFixed(1)}s'),
                  const SizedBox(width: 8),
                  _StatPill(label: 'Pistas', value: '${proj.tracks.length}'),
                  const SizedBox(width: 8),
                  _StatPill(label: 'Clipes', value: '$clipCount'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: CutFlowColors.bgCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CutFlowColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ATALHOS DE TECLADO',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: CutFlowColors.textMuted,
                ),
              ),
              SizedBox(height: 8),
              _ShortcutRow(keys: 'Espaço', label: 'Play / Pausar'),
              _ShortcutRow(keys: 'S', label: 'Cortar clipe no playhead'),
              _ShortcutRow(keys: 'Del', label: 'Excluir clipe'),
              _ShortcutRow(keys: 'Ctrl + Z', label: 'Desfazer'),
              _ShortcutRow(keys: 'Ctrl + Y', label: 'Refazer'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Dica: clique em qualquer clipe na timeline para editar velocidade, keyframes, chroma key, máscaras e transições.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: CutFlowColors.textMuted),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: CutFlowColors.bgCanvas,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: CutFlowColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: CutFlowColors.accent,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: CutFlowColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({required this.keys, required this.label});
  final String keys;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: CutFlowColors.bgCanvas,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: CutFlowColors.borderHighlight),
            ),
            child: Text(
              keys,
              style: const TextStyle(
                fontSize: 10.5,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
                color: CutFlowColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 11.5, color: CutFlowColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _BasicTab extends StatelessWidget {
  const _BasicTab({required this.controller, required this.clip});
  final EditorController controller;
  final TimelineClip clip;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Exact Precision Timing (Seconds / Tenths / Milliseconds)
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: CutFlowColors.bgCard,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: CutFlowColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'TEMPO EXATO (PRECISÃO EM MILÉSIMOS)',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: CutFlowColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _PrecisionNumberBox(
                      label: 'Início (s)',
                      value: clip.startTime,
                      step: controller.timeScale.stepSeconds,
                      onChanged: (v) => controller.updateSelectedClip(
                        (c) => c.copyWith(startTime: v.clamp(0.0, 3600.0)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PrecisionNumberBox(
                      label: 'Duração (s)',
                      value: clip.duration,
                      step: controller.timeScale.stepSeconds,
                      onChanged: (v) => controller.updateSelectedClip(
                        (c) => c.copyWith(duration: v.clamp(0.05, 600.0)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SliderRow(
          label: 'Velocidade',
          valueText: '${clip.speed.toStringAsFixed(2)}x',
          value: clip.speed,
          min: 0.1,
          max: 8.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(speed: v),
            recordHistory: false,
          ),
        ),
        _SliderRow(
          label: 'Volume',
          valueText: clip.isMuted ? 'Mudo' : '${(clip.volume * 100).round()}%',
          value: clip.volume,
          min: 0.0,
          max: 3.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(volume: v, isMuted: v == 0),
            recordHistory: false,
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: const Text('Silenciar áudio do clipe', style: TextStyle(fontSize: 12.5)),
          value: clip.isMuted,
          activeThumbColor: CutFlowColors.accent,
          onChanged: (v) => controller.updateSelectedClip((c) => c.copyWith(isMuted: v)),
        ),
        const Divider(height: 18),
        const Text(
          'Transformação, Rotação & Tempo',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: CutFlowColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              onPressed: () => controller.updateSelectedClip(
                (c) => c.copyWith(rotation: (c.rotation + 90) % 360),
              ),
              icon: const Icon(Icons.rotate_right_rounded, size: 15),
              label: Text('Girar (${clip.rotation}°)', style: const TextStyle(fontSize: 11.5)),
            ),
            FilterChip(
              label: const Text('Espelhar H', style: TextStyle(fontSize: 11)),
              selected: clip.flipHorizontal,
              onSelected: (v) => controller.updateSelectedClip(
                (c) => c.copyWith(flipHorizontal: v),
              ),
            ),
            FilterChip(
              label: const Text('Espelhar V', style: TextStyle(fontSize: 11)),
              selected: clip.flipVertical,
              onSelected: (v) => controller.updateSelectedClip(
                (c) => c.copyWith(flipVertical: v),
              ),
            ),
            FilterChip(
              label: const Text('Reverso', style: TextStyle(fontSize: 11)),
              selected: clip.isReversed,
              onSelected: (v) => controller.updateSelectedClip(
                (c) => c.copyWith(isReversed: v),
              ),
            ),
            if (clip.type == TrackType.video)
              ActionChip(
                avatar: const Icon(Icons.ac_unit_rounded, size: 14, color: CutFlowColors.accent),
                label: const Text('Congelar Quadro', style: TextStyle(fontSize: 11)),
                onPressed: controller.freezeFrameAtPlayhead,
              ),
          ],
        ),
        const SizedBox(height: 12),
        _SliderRow(
          label: 'Escala',
          valueText: '${(clip.scale * 100).round()}%',
          value: clip.scale,
          min: 0.3,
          max: 2.5,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(scale: v),
            recordHistory: false,
          ),
        ),
        _SliderRow(
          label: 'Opacidade',
          valueText: '${(clip.opacity * 100).round()}%',
          value: clip.opacity,
          min: 0.0,
          max: 1.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(opacity: v),
            recordHistory: false,
          ),
        ),
        const Divider(height: 22),
        // Keyframes (Quadros-chave)
        Row(
          children: [
            const Icon(Icons.diamond_rounded, size: 15, color: CutFlowColors.warning),
            const SizedBox(width: 6),
            const Text(
              'Keyframes (Animação)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: CutFlowColors.textSecondary,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: controller.addKeyframeAtPlayhead,
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text('Marcar', style: TextStyle(fontSize: 11.5)),
            ),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ActionChip(
              label: const Text('Ken Burns In', style: TextStyle(fontSize: 11)),
              onPressed: () => controller.applyKeyframePreset('kenBurnsIn'),
            ),
            ActionChip(
              label: const Text('Zoom Out', style: TextStyle(fontSize: 11)),
              onPressed: () => controller.applyKeyframePreset('kenBurnsOut'),
            ),
            ActionChip(
              label: const Text('Fade Dinâmico', style: TextStyle(fontSize: 11)),
              onPressed: () => controller.applyKeyframePreset('fadePulse'),
            ),
          ],
        ),
        if (clip.keyframes.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (int i = 0; i < clip.keyframes.length; i++)
                InputChip(
                  label: Text(
                    '◆ ${clip.keyframes[i].time.toStringAsFixed(1)}s (${(clip.keyframes[i].scale * 100).round()}%)',
                    style: const TextStyle(fontSize: 11),
                  ),
                  onDeleted: () => controller.removeKeyframeAt(i),
                ),
            ],
          ),
        ],
        const Divider(height: 22),
        // Studio Audio Tools
        const Text(
          'Áudio de Estúdio',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: CutFlowColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        _SliderRow(
          label: 'Fade In Áudio',
          valueText: '${clip.audioFadeIn.toStringAsFixed(1)}s',
          value: clip.audioFadeIn,
          min: 0.0,
          max: 3.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(audioFadeIn: v),
            recordHistory: false,
          ),
        ),
        _SliderRow(
          label: 'Fade Out Áudio',
          valueText: '${clip.audioFadeOut.toStringAsFixed(1)}s',
          value: clip.audioFadeOut,
          min: 0.0,
          max: 3.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(audioFadeOut: v),
            recordHistory: false,
          ),
        ),
        _SliderRow(
          label: 'Equalizador — Graves',
          valueText: '${clip.audioBass >= 0 ? '+' : ''}${clip.audioBass.toStringAsFixed(0)} dB',
          value: clip.audioBass,
          min: -12.0,
          max: 12.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(audioBass: v),
            recordHistory: false,
          ),
        ),
        _SliderRow(
          label: 'Equalizador — Agudos',
          valueText: '${clip.audioTreble >= 0 ? '+' : ''}${clip.audioTreble.toStringAsFixed(0)} dB',
          value: clip.audioTreble,
          min: -12.0,
          max: 12.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(audioTreble: v),
            recordHistory: false,
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: const Text('Redução de Ruído (FFmpeg)', style: TextStyle(fontSize: 12.5)),
          value: clip.noiseReduction,
          activeThumbColor: CutFlowColors.accent,
          onChanged: (v) =>
              controller.updateSelectedClip((c) => c.copyWith(noiseReduction: v)),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (clip.type == TrackType.video)
              OutlinedButton.icon(
                onPressed: () {
                  final ok = controller.extractAudioFromSelectedVideo();
                  if (ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Áudio extraído para a pista de Áudio!')),
                    );
                  }
                },
                icon: const Icon(Icons.audiotrack_rounded, size: 15),
                label: const Text('Extrair Áudio', style: TextStyle(fontSize: 11.5)),
              ),
            if (clip.mediaId != null)
              OutlinedButton.icon(
                onPressed: () async {
                  final api = RenderApiClient();
                  final segments = await api.detectSilences(clip.mediaId!);
                  if (!context.mounted) return;
                  if (segments.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Envie um vídeo/áudio real com pausas de silêncio para usar o Auto-Trim.',
                        ),
                      ),
                    );
                  } else {
                    final count = controller.applySilenceTrimSegments(segments);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Silêncios removidos! $count trechos ativos mantidos.'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.auto_fix_high_rounded, size: 15),
                label: const Text('Cortar Silêncios', style: TextStyle(fontSize: 11.5)),
              ),
          ],
        ),
      ],
    );
  }
}

class _ColorTab extends StatelessWidget {
  const _ColorTab({required this.controller, required this.clip});
  final EditorController controller;
  final TimelineClip clip;

  @override
  Widget build(BuildContext context) {
    final adj = clip.colorAdjustments;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text(
          'Filtros Visuais',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: CutFlowColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: FilterPreset.values.map((preset) {
            final selected = clip.filterPreset == preset;
            return ChoiceChip(
              label: Text(preset.label, style: const TextStyle(fontSize: 11.5)),
              selected: selected,
              selectedColor: CutFlowColors.accentPrimary,
              onSelected: (_) => controller.updateSelectedClip(
                (c) => c.copyWith(filterPreset: preset),
              ),
            );
          }).toList(),
        ),
        const Divider(height: 22),
        Row(
          children: [
            const Text(
              'Ajustes de Cor',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: CutFlowColors.textSecondary,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => controller.updateSelectedClip(
                (c) => c.copyWith(
                  filterPreset: FilterPreset.none,
                  colorAdjustments: const ColorAdjustments(),
                ),
              ),
              child: const Text('Resetar', style: TextStyle(fontSize: 11.5)),
            ),
          ],
        ),
        _SliderRow(
          label: 'Brilho',
          valueText: '${(adj.brightness * 100).round()}',
          value: adj.brightness,
          min: -1.0,
          max: 1.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(colorAdjustments: adj.copyWith(brightness: v)),
            recordHistory: false,
          ),
        ),
        _SliderRow(
          label: 'Contraste',
          valueText: '${(adj.contrast * 100).round()}%',
          value: adj.contrast,
          min: 0.2,
          max: 2.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(colorAdjustments: adj.copyWith(contrast: v)),
            recordHistory: false,
          ),
        ),
        _SliderRow(
          label: 'Saturação',
          valueText: '${(adj.saturation * 100).round()}%',
          value: adj.saturation,
          min: 0.0,
          max: 2.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(colorAdjustments: adj.copyWith(saturation: v)),
            recordHistory: false,
          ),
        ),
        _SliderRow(
          label: 'Exposição',
          valueText: '${(adj.exposure * 100).round()}',
          value: adj.exposure,
          min: -1.0,
          max: 1.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(colorAdjustments: adj.copyWith(exposure: v)),
            recordHistory: false,
          ),
        ),
        const Divider(height: 22),
        // Chroma Key (Green/Blue Screen)
        const Text(
          'Chroma Key (Tela Verde / Azul)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: CutFlowColors.textSecondary,
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: const Text('Ativar Chroma Key', style: TextStyle(fontSize: 12.5)),
          value: clip.chromaKeyEnabled,
          activeThumbColor: CutFlowColors.success,
          onChanged: (v) =>
              controller.updateSelectedClip((c) => c.copyWith(chromaKeyEnabled: v)),
        ),
        if (clip.chromaKeyEnabled) ...[
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Verde (#00FF00)', style: TextStyle(fontSize: 11)),
                selected: clip.chromaKeyColor.toUpperCase() == '#00FF00',
                onSelected: (_) => controller.updateSelectedClip(
                  (c) => c.copyWith(chromaKeyColor: '#00FF00'),
                ),
              ),
              ChoiceChip(
                label: const Text('Azul (#0000FF)', style: TextStyle(fontSize: 11)),
                selected: clip.chromaKeyColor.toUpperCase() == '#0000FF',
                onSelected: (_) => controller.updateSelectedClip(
                  (c) => c.copyWith(chromaKeyColor: '#0000FF'),
                ),
              ),
            ],
          ),
          _SliderRow(
            label: 'Tolerância',
            valueText: '${(clip.chromaKeySimilarity * 100).round()}%',
            value: clip.chromaKeySimilarity,
            min: 0.05,
            max: 0.55,
            onChanged: (v) => controller.updateSelectedClip(
              (c) => c.copyWith(chromaKeySimilarity: v),
              recordHistory: false,
            ),
          ),
          _SliderRow(
            label: 'Suavização',
            valueText: '${(clip.chromaKeyBlend * 100).round()}%',
            value: clip.chromaKeyBlend,
            min: 0.0,
            max: 0.35,
            onChanged: (v) => controller.updateSelectedClip(
              (c) => c.copyWith(chromaKeyBlend: v),
              recordHistory: false,
            ),
          ),
        ],
        const Divider(height: 22),
        // Masks / PiP
        const Text(
          'Máscara / Picture-in-Picture',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: CutFlowColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: MaskShape.values.map((m) {
            return ChoiceChip(
              label: Text(m.label, style: const TextStyle(fontSize: 11)),
              selected: clip.maskShape == m,
              selectedColor: CutFlowColors.accentPrimary,
              onSelected: (_) =>
                  controller.updateSelectedClip((c) => c.copyWith(maskShape: m)),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _TextTab extends StatelessWidget {
  const _TextTab({required this.controller, required this.clip});
  final EditorController controller;
  final TimelineClip clip;

  static const _swatches = [
    '#FFFFFF',
    '#22D3EE',
    '#FACC15',
    '#F43F5E',
    '#10B981',
    '#0B0D12',
    'transparent',
  ];

  @override
  Widget build(BuildContext context) {
    if (clip.type != TrackType.text) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Selecione um clipe de texto para editar legendas e animações.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CutFlowColors.textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => controller.addTextClip(text: 'Nova Legenda'),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Adicionar Texto Aqui'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text(
          'Conteúdo do Texto',
          style: TextStyle(fontSize: 12, color: CutFlowColors.textSecondary),
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: ValueKey('text_${clip.id}'),
          initialValue: clip.text,
          maxLines: 2,
          onChanged: (val) => controller.updateSelectedClip(
            (c) => c.copyWith(
              text: val,
              name: val.trim().isEmpty
                  ? 'Texto'
                  : (val.length > 18 ? '${val.substring(0, 18)}…' : val),
            ),
            recordHistory: false,
          ),
        ),
        const SizedBox(height: 12),
        _SliderRow(
          label: 'Tamanho da Fonte',
          valueText: '${clip.fontSize.round()} px',
          value: clip.fontSize,
          min: 16,
          max: 72,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(fontSize: v),
            recordHistory: false,
          ),
        ),
        _SliderRow(
          label: 'Espaçamento de Letras',
          valueText: '${clip.letterSpacing.toStringAsFixed(1)} px',
          value: clip.letterSpacing,
          min: -2.0,
          max: 12.0,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(letterSpacing: v),
            recordHistory: false,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            FilterChip(
              label: const Text('Negrito', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              selected: clip.fontBold,
              onSelected: (v) => controller.updateSelectedClip((c) => c.copyWith(fontBold: v)),
            ),
            FilterChip(
              label: const Text('Itálico', style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
              selected: clip.fontItalic,
              onSelected: (v) => controller.updateSelectedClip((c) => c.copyWith(fontItalic: v)),
            ),
            FilterChip(
              label: const Text('Contorno', style: TextStyle(fontSize: 11)),
              selected: clip.textStroke,
              onSelected: (v) => controller.updateSelectedClip((c) => c.copyWith(textStroke: v)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Text('Alinhamento', style: TextStyle(fontSize: 12, color: CutFlowColors.textSecondary)),
            const Spacer(),
            for (final align in [
              ('left', Icons.format_align_left_rounded),
              ('center', Icons.format_align_center_rounded),
              ('right', Icons.format_align_right_rounded),
            ])
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                color: clip.textAlign == align.$1 ? CutFlowColors.accent : CutFlowColors.textMuted,
                onPressed: () => controller.updateSelectedClip((c) => c.copyWith(textAlign: align.$1)),
                icon: Icon(align.$2),
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Text('Cor do Texto', style: TextStyle(fontSize: 12, color: CutFlowColors.textSecondary)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: _swatches.where((s) => s != 'transparent').map((hex) {
            final selected = clip.textColor.toUpperCase() == hex;
            return GestureDetector(
              onTap: () => controller.updateSelectedClip((c) => c.copyWith(textColor: hex)),
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: parseHexColor(hex),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? CutFlowColors.accent : CutFlowColors.border,
                    width: selected ? 2.5 : 1,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        const Text('Fundo da Legenda', style: TextStyle(fontSize: 12, color: CutFlowColors.textSecondary)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: _swatches.map((hex) {
            final selected = clip.backgroundColor.toLowerCase() == hex.toLowerCase();
            final isClear = hex == 'transparent';
            return GestureDetector(
              onTap: () => controller.updateSelectedClip(
                (c) => c.copyWith(backgroundColor: hex),
              ),
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: isClear ? CutFlowColors.bgCanvas : parseHexColor(hex),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? CutFlowColors.accent : CutFlowColors.border,
                    width: selected ? 2.5 : 1,
                  ),
                ),
                child: isClear
                    ? const Icon(Icons.block_rounded, size: 14, color: CutFlowColors.textMuted)
                    : null,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        const Text('Animação', style: TextStyle(fontSize: 12, color: CutFlowColors.textSecondary)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: TextAnimationType.values.map((anim) {
            return ChoiceChip(
              label: Text(anim.label, style: const TextStyle(fontSize: 11.5)),
              selected: clip.textAnimation == anim,
              selectedColor: CutFlowColors.accentPrimary,
              onSelected: (_) => controller.updateSelectedClip(
                (c) => c.copyWith(textAnimation: anim),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _TransitionTab extends StatelessWidget {
  const _TransitionTab({required this.controller, required this.clip});
  final EditorController controller;
  final TimelineClip clip;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text(
          'Transição de Entrada',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: CutFlowColors.textSecondary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: TransitionType.values.map((t) {
            return ChoiceChip(
              label: Text(t.label, style: const TextStyle(fontSize: 11.5)),
              selected: clip.transitionIn == t,
              selectedColor: CutFlowColors.accentPrimary,
              onSelected: (_) => controller.updateSelectedClip(
                (c) => c.copyWith(transitionIn: t),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        const Text(
          'Transição de Saída',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: CutFlowColors.textSecondary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: TransitionType.values.map((t) {
            return ChoiceChip(
              label: Text(t.label, style: const TextStyle(fontSize: 11.5)),
              selected: clip.transitionOut == t,
              selectedColor: CutFlowColors.accentPrimary,
              onSelected: (_) => controller.updateSelectedClip(
                (c) => c.copyWith(transitionOut: t),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _SliderRow(
          label: 'Duração da Transição',
          valueText: '${clip.transitionDuration.toStringAsFixed(2)}s',
          value: clip.transitionDuration,
          min: 0.2,
          max: 1.5,
          onChanged: (v) => controller.updateSelectedClip(
            (c) => c.copyWith(transitionDuration: v),
            recordHistory: false,
          ),
        ),
      ],
    );
  }
}

class _PrecisionNumberBox extends StatelessWidget {
  const _PrecisionNumberBox({
    required this.label,
    required this.value,
    required this.step,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double step;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: CutFlowColors.bgCanvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CutFlowColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 9.5, color: CutFlowColors.textMuted)),
          const SizedBox(height: 4),
          Row(
            children: [
              InkWell(
                onTap: () => onChanged(value - step),
                child: const Icon(Icons.remove_circle_outline_rounded, size: 16, color: CutFlowColors.textSecondary),
              ),
              Expanded(
                child: Text(
                  value.toStringAsFixed(3),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    color: CutFlowColors.accent,
                  ),
                ),
              ),
              InkWell(
                onTap: () => onChanged(value + step),
                child: const Icon(Icons.add_circle_outline_rounded, size: 16, color: CutFlowColors.accent),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            const Spacer(),
            Text(
              valueText,
              style: const TextStyle(
                fontSize: 11.5,
                fontFamily: 'monospace',
                color: CutFlowColors.accent,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
