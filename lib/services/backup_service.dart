import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import '../core/database.dart';

class BackupService {
  static const _tablesRequises = ['articles', 'ventes', 'lignes_vente', 'clients'];

  /// Crée une copie complète de la base et ouvre le partage.
  static Future<void> sauvegarder() async {
    final db = await DatabaseHelper.instance.database;
    // Fusionne le journal WAL éventuel dans le fichier principal
    try { await db.rawQuery('PRAGMA wal_checkpoint(FULL)'); } catch (_) {}
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now());
    final dest = p.join(dir.path, 'ANK_sauvegarde_$stamp.db');
    await File(db.path).copy(dest);
    await Share.shareXFiles([XFile(dest)], subject: 'Sauvegarde ANK $stamp');
  }

  /// Remplace toute la base locale par le fichier choisi.
  /// Lève une erreur lisible si le fichier n'est pas une sauvegarde ANK.
  static Future<void> restaurer(String cheminFichier) async {
    final source = File(cheminFichier);
    if (!await source.exists()) throw 'Fichier introuvable';

    final entete = await source.openRead(0, 16).first;
    if (String.fromCharCodes(entete.take(15)) != 'SQLite format 3') {
      throw 'Ce fichier n\'est pas une sauvegarde ANK valide';
    }

    // Copie de travail pour ne pas toucher au fichier d'origine
    final tmp = p.join((await getTemporaryDirectory()).path, 'ank_restore.db');
    await source.copy(tmp);

    final test = await openDatabase(tmp, readOnly: true);
    try {
      final noms = (await test.rawQuery(
              "SELECT name FROM sqlite_master WHERE type='table'"))
          .map((r) => r['name'] as String)
          .toSet();
      for (final t in _tablesRequises) {
        if (!noms.contains(t)) {
          throw 'Ce fichier n\'est pas une sauvegarde ANK valide';
        }
      }
    } finally {
      await test.close();
    }

    final helper = DatabaseHelper.instance;
    final cible = (await helper.database).path;
    final ancienne = '$cible.avant_restauration';

    await helper.fermer();
    try {
      await File(cible).copy(ancienne);
      for (final suffixe in ['-wal', '-shm', '-journal']) {
        final f = File('$cible$suffixe');
        if (await f.exists()) await f.delete();
      }
      await File(tmp).copy(cible);
      // Rouvre : applique les migrations si la sauvegarde est plus ancienne
      await helper.database;
    } catch (e) {
      await helper.fermer();
      if (await File(ancienne).exists()) {
        await File(ancienne).copy(cible);
      }
      await helper.database;
      throw 'Restauration annulée, données conservées ($e)';
    } finally {
      if (await File(tmp).exists()) await File(tmp).delete();
    }
  }
}
