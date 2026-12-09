import 'package:flutter/material.dart';
import '../app/app_version.dart';
import '../app/theme.dart';
import '../models/editor_models.dart';
import '../services/render_api_client.dart';
import '../state/editor_controller.dart';
import '../widgets/common/update_dialog.dart';
import 'editor_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<VideoProject> _savedProjects = const [];

  @override
  void initState() {
    super.initState();
    _loadSavedProjects();
  }

  Future<void> _loadSavedProjects() async {
    final list = await RenderApiClient().listProjects();
    if (!mounted) return;
    setState(() => _savedProjects = list);
  }

  Future<void> _openEditor(VideoProject project) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => EditorScreen(initialProject: project),
      ),
    );
    _loadSavedProjects();
  }

  Future<void> _deleteSaved(String id) async {
    await RenderApiClient().deleteProject(id);
    _loadSavedProjects();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = CutFlowBreakpoints.isDesktop(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1020),
            child: ListView(
              padding: EdgeInsets.all(isDesktop ? 32 : 18),
              children: [
                // Brand Header
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [CutFlowColors.accentPrimary, CutFlowColors.accent],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.movie_filter_rounded, color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CutFlow Studio',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          Text(
                            'Editor de vídeos Pro para Celular & Desktop',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: CutFlowColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => const UpdateDialog(),
                      ),
                      icon: const Icon(Icons.system_update_rounded, size: 16),
                      label: Text(
                        isDesktop ? 'v$kAppVersion • Atualizar' : 'v$kAppVersion',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Hero CTA Banner
                Container(
                  padding: EdgeInsets.all(isDesktop ? 28 : 20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1D4ED8), Color(0xFF0E7490)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Crie vídeos incríveis em qualquer tela',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Timeline multipista com snap magnético, keyframes, chroma key, máscaras PiP, waveform, legendas automáticas e exportação 4K via FFmpeg.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: () =>
                                _openEditor(EditorController.createDemoProject()),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF0B0D12),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text(
                              'Abrir Projeto Demo',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _openEditor(EditorController.createEmptyProject()),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            ),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Projeto em Branco'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Quick Aspect Ratio Formats
                const Text(
                  'Começar por formato',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossCount = constraints.maxWidth >= 640 ? 3 : 1;
                    return GridView.count(
                      crossAxisCount: crossCount,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: crossCount == 1 ? 3.2 : 1.7,
                      children: [
                        _FormatCard(
                          icon: Icons.ondemand_video_rounded,
                          ratio: AspectRatioPreset.landscape16x9,
                          accent: CutFlowColors.accentPrimary,
                          onTap: () => _openEditor(
                            EditorController.createEmptyProject(
                              name: 'Vídeo YouTube 16:9',
                              aspectRatio: AspectRatioPreset.landscape16x9,
                            ),
                          ),
                        ),
                        _FormatCard(
                          icon: Icons.smartphone_rounded,
                          ratio: AspectRatioPreset.portrait9x16,
                          accent: CutFlowColors.trackText,
                          onTap: () => _openEditor(
                            EditorController.createEmptyProject(
                              name: 'Reels / TikTok 9:16',
                              aspectRatio: AspectRatioPreset.portrait9x16,
                            ),
                          ),
                        ),
                        _FormatCard(
                          icon: Icons.crop_square_rounded,
                          ratio: AspectRatioPreset.square1x1,
                          accent: CutFlowColors.accent,
                          onTap: () => _openEditor(
                            EditorController.createEmptyProject(
                              name: 'Post Feed 1:1',
                              aspectRatio: AspectRatioPreset.square1x1,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Templates Prontos
                const Text(
                  'Templates Prontos',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.bolt_rounded, size: 16, color: CutFlowColors.trackText),
                      label: const Text('Reels Viral 9:16'),
                      onPressed: () => _openEditor(EditorController.createReelsTemplate()),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.campaign_rounded, size: 16, color: CutFlowColors.accent),
                      label: const Text('Anúncio Dinâmico 1:1'),
                      onPressed: () => _openEditor(EditorController.createPromoTemplate()),
                    ),
                  ],
                ),

                if (_savedProjects.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  const Text(
                    'Projetos Salvos',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  for (final proj in _savedProjects)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.folder_special_rounded, color: CutFlowColors.accent),
                        title: Text(proj.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${proj.aspectRatio.code} • ${proj.totalDuration.toStringAsFixed(1)}s • ${proj.tracks.length} pistas',
                          style: const TextStyle(fontSize: 12, color: CutFlowColors.textSecondary),
                        ),
                        trailing: IconButton(
                          tooltip: 'Excluir projeto salvo',
                          icon: const Icon(Icons.delete_outline_rounded, color: CutFlowColors.danger),
                          onPressed: () => _deleteSaved(proj.id),
                        ),
                        onTap: () => _openEditor(proj),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FormatCard extends StatelessWidget {
  const _FormatCard({
    required this.icon,
    required this.ratio,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final AspectRatioPreset ratio;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: CutFlowColors.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: CutFlowColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ratio.code,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    ratio.label,
                    style: const TextStyle(fontSize: 12, color: CutFlowColors.textSecondary),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: CutFlowColors.textMuted),
          ],
        ),
      ),
    );
  }
}
