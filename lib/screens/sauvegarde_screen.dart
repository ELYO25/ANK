import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/backup_service.dart';
import '../widgets/argon_bottom_nav.dart';
import '../widgets/argon_card.dart';
import '../widgets/argon_drawer.dart';

class SauvegardeScreen extends StatefulWidget {
  const SauvegardeScreen({super.key});
  @override
  State<SauvegardeScreen> createState() => _SauvegardeScreenState();
}

class _SauvegardeScreenState extends State<SauvegardeScreen> {
  bool _busy = false;

  Future<void> _sauvegarder() async {
    setState(() => _busy = true);
    try {
      await BackupService.sauvegarder();
    } catch (e) {
      if (mounted) showArgonSnackbar(context, 'Erreur : $e', isError: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _restaurer() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any);
    final path = res?.files.first.path;
    if (path == null || !mounted) return;

    final ok = await showArgonConfirm(
      context,
      title: 'Remplacer toutes les données ?',
      message: 'Toutes les données de cet appareil (articles, ventes, '
          'clients, salaires…) seront REMPLACÉES par celles du fichier choisi.',
      confirmLabel: 'Restaurer',
      confirmColor: ArgonColors.danger,
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await BackupService.restaurer(path);
      if (!mounted) return;
      showArgonSnackbar(context, '✅ Données restaurées', isSuccess: true);
      Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showArgonSnackbar(context, '$e', isError: true);
      }
    }
  }

  Widget _carte(IconData icone, Color couleur, String titre, String texte,
      String bouton, VoidCallback action) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icone, color: couleur, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(titre,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
              ),
            ]),
            const SizedBox(height: 10),
            Text(texte, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _busy ? null : action,
                child: Text(bouton),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArgonColors.background,
      drawer: const ArgonDrawer(currentIndex: 9),
      bottomNavigationBar: const ArgonBottomNav(currentIndex: 0),
      appBar: AppBar(title: const Text('Sauvegarde')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          const SizedBox(height: 8),
          _carte(
            Icons.cloud_upload_rounded,
            ArgonColors.success,
            'Sauvegarder les données',
            'Crée un fichier unique contenant tout (articles, ventes, clients, '
                'crédits, salaires, notes). Envoyez-le par WhatsApp, Bluetooth, '
                'e-mail ou enregistrez-le sur la carte mémoire. Aucune connexion '
                'internet n\'est requise pour la copie vers une clé ou un autre téléphone.',
            'Créer et partager la sauvegarde',
            _sauvegarder,
          ),
          _carte(
            Icons.settings_backup_restore_rounded,
            ArgonColors.danger,
            'Restaurer une sauvegarde',
            'Choisissez un fichier de sauvegarde ANK (.db). ATTENTION : toutes '
                'les données actuelles de cet appareil seront remplacées. '
                'Utile pour copier la base d\'un appareil vers un autre.',
            'Choisir un fichier à restaurer',
            _restaurer,
          ),
        ],
      ),
    );
  }
}
