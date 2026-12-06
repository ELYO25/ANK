import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' as excel;

import '../core/database.dart';
import '../core/theme.dart';

class ExcelImportWidget extends StatefulWidget {
  final VoidCallback onImported;
  const ExcelImportWidget({required this.onImported});

  @override
  State<ExcelImportWidget> createState() => _ExcelImportWidgetState();
}

class _ExcelImportWidgetState extends State<ExcelImportWidget> {
  final _db = DatabaseHelper.instance;
  bool _loading = false;
  String? _message;
  bool _isSuccess = false;

  static String _norm(String s) {
    const from = 'àâäáãéèêëíîïìóôöòõúùûüçñ';
    const to = 'aaaaaeeeeiiiiooooouuuucn';
    var r = s.toLowerCase();
    for (var i = 0; i < from.length; i++) {
      r = r.replaceAll(from[i], to[i]);
    }
    return r.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  }

  static String? _colKey(String h) {
    final n = _norm(h);
    if (n.contains('prix') && n.contains('achat')) return 'prix_achat';
    if (n.contains('prix') && n.contains('vente')) return 'prix_vente';
    if (n == 'nom' || n == 'article' || n == 'designation') return 'nom';
    if (n.contains('ref')) return 'reference';
    if (n.contains('categ')) return 'categorie';
    if (n.contains('unite')) return 'unite';
    return null;
  }

  static double? _num(String? s) {
    if (s == null) return null;
    final c = s
        .replaceAll(RegExp(r'[^0-9,.\-]'), '')
        .replaceAll(',', '.');
    if (c.isEmpty) return null;
    return double.tryParse(c);
  }

  Future<void> _pickAndImport() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls'],
    );

    if (result == null) return;

    setState(() {
      _loading = true;
      _message = null;
      _isSuccess = false;
    });

    try {
      final file = result.files.first;
      final bytes = await file.xFile.readAsBytes();
      final excelFile = excel.Excel.decodeBytes(bytes);

      final sheet = excelFile.tables.keys.first;
      final rows = excelFile.tables[sheet]?.rows ?? [];

      if (rows.isEmpty) {
        throw 'Fichier Excel vide';
      }

      final headers = <String, int>{};
      final headerRow = rows.first;
      for (int i = 0; i < headerRow.length; i++) {
        final key = _colKey(headerRow[i]?.value?.toString() ?? '');
        if (key != null && !headers.containsKey(key)) headers[key] = i;
      }

      if (!headers.containsKey('nom')) {
        throw 'Colonne obligatoire manquante : "Nom"';
      }

      String? cell(List<excel.Data?> row, String key) {
        final idx = headers[key];
        if (idx == null || idx >= row.length) return null;
        final v = row[idx]?.value?.toString().trim();
        return (v == null || v.isEmpty) ? null : v;
      }

      final categories = await _db.getCategories();
      final unites = await _db.getUnites();
      final catIds = {
        for (final c in categories)
          (c['nom'] as String).toLowerCase(): c['id'] as int,
      };
      final uniteIds = {
        for (final u in unites)
          (u['nom'] as String).toLowerCase(): u['id'] as int,
      };

      // Dédoublonnage dans le fichier : la dernière ligne l'emporte
      final parNom = <String, Map<String, dynamic>>{};
      int ignorees = 0;

      for (int i = 1; i < rows.length; i++) {
        final row = rows[i];
        final nom = cell(row, 'nom');
        if (nom == null) continue;

        final art = <String, dynamic>{'nom': nom};

        final ref = cell(row, 'reference');
        if (ref != null) art['reference'] = ref;

        final pv = _num(cell(row, 'prix_vente'));
        final pa = _num(cell(row, 'prix_achat'));
        if (pv != null) art['prix_vente'] = pv;
        if (pa != null) art['prix_achat'] = pa;

        final catNom = cell(row, 'categorie');
        int? catId;
        if (catNom != null) {
          catId = catIds[catNom.toLowerCase()];
          if (catId == null) {
            catId = await _db.insertCategorie({'nom': catNom});
            catIds[catNom.toLowerCase()] = catId;
          }
          art['categorie_id'] = catId;
        }

        final uniteNom = cell(row, 'unite');
        if (uniteNom != null) {
          var uId = uniteIds[uniteNom.toLowerCase()];
          if (uId == null) {
            uId = await _db.insertUnite({
              'nom': uniteNom,
              'categorie_id': catId,
            });
            uniteIds[uniteNom.toLowerCase()] = uId;
          }
          art['unite_id'] = uId;
        }

        if (parNom.containsKey(nom.toLowerCase())) ignorees++;
        parNom[nom.toLowerCase()] = art;
      }

      if (parNom.isEmpty) {
        throw 'Aucun article valide à importer';
      }

      final res = await _db.importArticlesBatch(parNom.values.toList());

      setState(() {
        _loading = false;
        _isSuccess = true;
        _message = '${res['ajoutes']} ajouté(s), ${res['modifies']} mis à jour'
            '${ignorees > 0 ? ', $ignorees doublon(s) du fichier fusionné(s)' : ''} 🎉';
      });

      widget.onImported();

      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) Navigator.pop(context);
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _isSuccess = false;
        _message = 'Erreur : $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.upload_file_rounded,
                  color: ArgonColors.success, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Importer depuis Excel',
                        style: TextStyle(
                          fontSize:   16,
                          fontWeight: FontWeight.w700,
                          color:      ArgonColors.dark,
                        )),
                    Text('Format : .xlsx ou .xls',
                        style: TextStyle(
                          fontSize:   11,
                          color:      ArgonColors.secondary,
                        )),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ✅ Guide des colonnes
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color:        ArgonColors.info.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: ArgonColors.info.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Colonnes requises :',
                    style: TextStyle(
                      fontSize:   12,
                      fontWeight: FontWeight.w600,
                      color:      ArgonColors.info,
                    )),
                const SizedBox(height: 8),
                _buildColumnInfo('nom', 'Nom de l\'article', true),
                _buildColumnInfo('prix_vente', 'Prix de vente (Ar)', true),
                const SizedBox(height: 12),
                const Text('Colonnes optionnelles :',
                    style: TextStyle(
                      fontSize:   12,
                      fontWeight: FontWeight.w600,
                      color:      ArgonColors.secondary,
                    )),
                const SizedBox(height: 8),
                _buildColumnInfo('reference', 'Référence', false),
                _buildColumnInfo(
                    'categorie', 'Catégorie (créée auto si absente)', false),
                _buildColumnInfo('unite',
                    'Unité de vente (créée auto si absente)',
                    false),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ✅ Message d'erreur ou succès
          if (_message != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:        (_isSuccess
                        ? ArgonColors.success
                        : ArgonColors.danger)
                    .withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: (_isSuccess
                          ? ArgonColors.success
                          : ArgonColors.danger)
                      .withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isSuccess
                        ? Icons.check_circle_rounded
                        : Icons.error_rounded,
                    color: _isSuccess
                        ? ArgonColors.success
                        : ArgonColors.danger,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(_message!,
                        style: TextStyle(
                          color: _isSuccess
                              ? ArgonColors.success
                              : ArgonColors.danger,
                          fontSize: 12,
                        )),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ✅ Bouton d'import
          SizedBox(
            width:  double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _pickAndImport,
              style: ElevatedButton.styleFrom(
                backgroundColor: ArgonColors.success,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.upload_rounded, color: Colors.white),
              label: Text(
                _loading ? 'Import en cours...' : 'Sélectionner fichier',
                style: const TextStyle(
                  color:      Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize:   14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ✅ Exemple
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color:        Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Exemple :',
                    style: TextStyle(
                      fontSize:   11,
                      fontWeight: FontWeight.w600,
                      color:      ArgonColors.secondary,
                    )),
                const SizedBox(height: 6),
                const Text(
                  'nom | reference | categorie | unite | prix_vente\n'
                  'Tomate | REF001 | Fruits | KG | 2500\n'
                  'Riz | REF002 | Céréales | Sac | 15000',
                  style: TextStyle(
                    fontSize:   10,
                    color:      ArgonColors.dark,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColumnInfo(String col, String desc, bool required) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color:        (required
                      ? ArgonColors.danger
                      : ArgonColors.secondary)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Center(
              child: Text(
                required ? '*' : '○',
                style: TextStyle(
                  color:      required
                      ? ArgonColors.danger
                      : ArgonColors.secondary,
                  fontWeight: FontWeight.w700,
                  fontSize:   10,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(col,
                    style: const TextStyle(
                      fontSize:   11,
                      fontWeight: FontWeight.w600,
                      color:      ArgonColors.dark,
                      fontFamily: 'monospace',
                    )),
                Text(desc,
                    style: const TextStyle(
                      fontSize:   10,
                      color:      ArgonColors.secondary,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}