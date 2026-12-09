import 'package:flutter/material.dart';
import '../../app/app_version.dart';
import '../../app/theme.dart';
import '../../services/update_service.dart';

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key});

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  final TextEditingController _repoCtrl =
      TextEditingController(text: kDefaultUpdateRepo);

  bool _checking = false;
  bool _downloading = false;
  double _downloadProgress = 0.0;
  UpdateCheckResult? _result;
  String? _statusMessage;

  @override
  void dispose() {
    _repoCtrl.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _statusMessage = null;
    });
    final res = await UpdateService.checkForUpdates(
      githubRepo: _repoCtrl.text,
      currentVersion: kAppVersion,
    );
    if (!mounted) return;
    setState(() {
      _checking = false;
      _result = res;
    });
  }

  Future<void> _installUpdate() async {
    final res = _result;
    if (res == null || res.downloadUrl == null) return;
    setState(() {
      _downloading = true;
      _downloadProgress = 0.0;
      _statusMessage = 'Baixando instalador ${res.assetName ?? ''}...';
    });
    try {
      final path = await UpdateService.downloadAndRunInstaller(
        downloadUrl: res.downloadUrl!,
        filename: res.assetName ?? 'CutFlowStudio-Setup.exe',
        onProgress: (p) {
          if (mounted) setState(() => _downloadProgress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _statusMessage = 'Instalador iniciado ($path). O app será atualizado.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _statusMessage = 'Erro ao baixar atualização: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = _result;
    return AlertDialog(
      backgroundColor: CutFlowColors.bgPanel,
      title: const Row(
        children: [
          Icon(Icons.system_update_rounded, color: CutFlowColors.accent),
          SizedBox(width: 8),
          Text('Atualizações do CutFlow', style: TextStyle(fontSize: 16)),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Versão instalada: v$kAppVersion',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: CutFlowColors.accent,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _repoCtrl,
              enabled: !_checking && !_downloading,
              decoration: const InputDecoration(
                labelText: 'Repositório GitHub (usuario/repositorio)',
                hintText: 'seu-usuario/cutflow-studio',
              ),
            ),
            const SizedBox(height: 12),
            if (_checking)
              const LinearProgressIndicator(color: CutFlowColors.accent),
            if (res != null && !_checking) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CutFlowColors.bgCanvas,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: res.error != null
                        ? CutFlowColors.warning
                        : res.hasUpdate
                            ? CutFlowColors.success
                            : CutFlowColors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      res.error != null
                          ? res.error!
                          : res.hasUpdate
                              ? 'Nova versão disponível: ${res.latestVersion}!'
                              : 'Você já está na versão mais recente (${res.latestVersion}).',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: res.error != null
                            ? CutFlowColors.warning
                            : res.hasUpdate
                                ? CutFlowColors.success
                                : CutFlowColors.textPrimary,
                      ),
                    ),
                    if (res.releaseNotes.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        res.releaseNotes,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: CutFlowColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (_downloading) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: _downloadProgress > 0 ? _downloadProgress : null,
                color: CutFlowColors.accent,
              ),
            ],
            if (_statusMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _statusMessage!,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: CutFlowColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _downloading ? null : () => Navigator.pop(context),
          child: const Text('Fechar'),
        ),
        if (res != null && res.hasUpdate && res.downloadUrl != null)
          FilledButton.icon(
            onPressed: _downloading ? null : _installUpdate,
            icon: const Icon(Icons.download_rounded, size: 17),
            label: const Text('Baixar e Instalar'),
          )
        else
          FilledButton.icon(
            onPressed: _checking || _downloading ? null : _check,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('Verificar Atualizações'),
          ),
      ],
    );
  }
}
