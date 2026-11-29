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

  // ✅ En-têtes attendus (insensible à la casse)
  static const _headersExpected = [
    'nom',
    'reference',
    'categorie',
    'unite',
    'prix_vente',
  ];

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

      // ✅ Récupérer les en-têtes (1ère ligne)
      final headerRow = rows.first;
      final headers = <String, int>{};

      for (int i = 0; i < headerRow.length; i++) {
        final cellValue =
            headerRow[i]?.value?.toString().trim().toLowerCase() ?? '';
        for (final expected in _headersExpected) {
          if (cellValue.contains(expected)) {
            headers[expected] = i;
            break;
          }
        }
      }

      // ✅ Vérifier que les colonnes obligatoires existent
      if (!headers.containsKey('nom') || !headers.containsKey('prix_vente')) {
        throw 'Colonnes obligatoires manquantes : "nom" et "prix_vente"';
      }

      // ✅ Récupérer les catégories et unités existantes
      final categories = await _db.getCategories();
      final unites = await _db.getUnites();

      // ✅ Importer les lignes (à partir de la 2ème ligne)
      final articlesToInsert = <Map<String, dynamic>>[];
      int inserted = 0;

      for (int i = 1; i < rows.length; i++) {
        final row = rows[i];

        // Récupérer les données
        final nom = row[headers['nom']!]?.value?.toString().trim() ?? '';
        if (nom.isEmpty) continue; // Ignorer les lignes sans nom

        final reference =
            row[headers['reference']!]?.value?.toString().trim();
        final categorieName =
            row[headers['categorie']!]?.value?.toString().trim();
        final uniteName = row[headers['unite']!]?.value?.toString().trim();
        final prixVenteStr =
            row[headers['prix_vente']!]?.value?.toString().trim() ?? '0';

        // ✅ Parser le prix de vente
        double prixVente = 0;
        try {
          prixVente = double.parse(prixVenteStr);
        } catch (e) {
          prixVente = 0;
        }

        // ✅ Trouver ou créer la catégorie
        int? categorieId;
        if (categorieName != null && categorieName.isNotEmpty) {
          final existing = categories.firstWhere(
            (c) => (c['nom'] as String).toLowerCase() == categorieName.toLowerCase(),
            orElse: () => {},
          );
          if (existing.isNotEmpty) {
            categorieId = existing['id'] as int;
          } else {
            categorieId = await _db.insertCategorie({'nom': categorieName});
          }
        }

        // ✅ Trouver ou créer l'unité
        int? uniteId;
        if (uniteName != null && uniteName.isNotEmpty) {
          final existing = unites.firstWhere(
            (u) => (u['nom'] as String).toLowerCase() == uniteName.toLowerCase(),
            orElse: () => {},
          );
          if (existing.isNotEmpty) {
            uniteId = existing['id'] as int;
          } else {
            // ✅ Créer automatiquement l'unité
            uniteId = await _db.insertUnite({
              'nom': uniteName,
              'categorie_id': categorieId,
            });
          }
        }

        // ✅ Construire l'article
        final article = {
          'nom': nom,
          'reference': reference,
          'categorie_id': categorieId,
          'unite_id': uniteId,
          'prix_vente': prixVente,
          'prix_achat': 0,
          'quantite': 0,
          'seuil_alerte': 5,
        };

        articlesToInsert.add(article);
        inserted++;
      }

      if (articlesToInsert.isEmpty) {
        throw 'Aucun article valide à importer';
      }

      // ✅ Importer en batch
      final count = await _db.importArticlesBatch(articlesToInsert);

      setState(() {
        _loading = false;
        _isSuccess = true;
        _message = '$count article(s) importé(s) avec succès ! 🎉';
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