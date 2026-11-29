import 'package:excel/excel.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

import '../core/database.dart';
import '../models/article.dart';

class ExcelExportService {
  static final _db = DatabaseHelper.instance;

  /// ✅ Exporter tous les articles en Excel
  static Future<void> exportArticles() async {
    try {
      final articlesData = await _db.getArticles();
      final articles = articlesData.map(Article.fromMap).toList();

      if (articles.isEmpty) {
        throw 'Aucun article à exporter';
      }

      final excel = Excel.createExcel();
      final sheet = excel['Articles'];

      final headerStyle = CellStyle(
        fontColorHex: ExcelColor.white,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        bold: true,
      );

      final dataStyle = CellStyle(
        verticalAlign: VerticalAlign.Center,
      );

      final headers = [
        'Nom',
        'Référence',
        'Catégorie',
        'Unité',
        'Prix Achat (Ar)',
        'Prix Vente (Ar)',
      ];

      for (int i = 0; i < headers.length; i++) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(
            columnIndex: i,
            rowIndex: 0,
          ),
        );

        cell.value = TextCellValue(headers[i]);
        cell.cellStyle = headerStyle;
      }

      for (int i = 0; i < articles.length; i++) {
        final a = articles[i];
        final rowIndex = i + 1;

        sheet
            .cell(CellIndex.indexByColumnRow(
              columnIndex: 0,
              rowIndex: rowIndex,
            ))
          ..value = TextCellValue(a.nom)
          ..cellStyle = dataStyle;

        sheet
            .cell(CellIndex.indexByColumnRow(
              columnIndex: 1,
              rowIndex: rowIndex,
            ))
          ..value = TextCellValue(a.reference ?? '')
          ..cellStyle = dataStyle;

        sheet
            .cell(CellIndex.indexByColumnRow(
              columnIndex: 2,
              rowIndex: rowIndex,
            ))
          ..value = TextCellValue(a.categorieNom ?? '')
          ..cellStyle = dataStyle;

        sheet
            .cell(CellIndex.indexByColumnRow(
              columnIndex: 3,
              rowIndex: rowIndex,
            ))
          ..value = TextCellValue(a.uniteNom ?? '')
          ..cellStyle = dataStyle;

        sheet
            .cell(CellIndex.indexByColumnRow(
              columnIndex: 4,
              rowIndex: rowIndex,
            ))
          ..value = DoubleCellValue(a.prixAchat)
          ..cellStyle = dataStyle;

        sheet
            .cell(CellIndex.indexByColumnRow(
              columnIndex: 5,
              rowIndex: rowIndex,
            ))
          ..value = DoubleCellValue(a.prixVente)
          ..cellStyle = dataStyle;
      }

      sheet.setColumnWidth(0, 25);
      sheet.setColumnWidth(1, 15);
      sheet.setColumnWidth(2, 15);
      sheet.setColumnWidth(3, 12);
      sheet.setColumnWidth(4, 18);
      sheet.setColumnWidth(5, 18);

      await _saveAndShare(excel, 'Articles_ANK');
    } catch (e) {
      throw 'Erreur export : $e';
    }
  }

  /// ✅ Export catégorie
  static Future<void> exportArticlesByCategory(
    int categoryId,
    String categoryName,
  ) async {
    try {
      final articlesData = await _db.getArticles();

      final articles = articlesData
          .map(Article.fromMap)
          .where((a) => a.categorieId == categoryId)
          .toList();

      if (articles.isEmpty) {
        throw 'Aucun article dans cette catégorie';
      }

      final excel = Excel.createExcel();
      final sheet = excel['Articles'];

      final headerStyle = CellStyle(
        fontColorHex: ExcelColor.white,
        horizontalAlign: HorizontalAlign.Center,
        bold: true,
      );

      final headers = [
        'Nom',
        'Référence',
        'Unité',
        'Prix Achat (Ar)',
        'Prix Vente (Ar)',
      ];

      for (int i = 0; i < headers.length; i++) {
        sheet
            .cell(CellIndex.indexByColumnRow(
              columnIndex: i,
              rowIndex: 0,
            ))
          ..value = TextCellValue(headers[i])
          ..cellStyle = headerStyle;
      }

      for (int i = 0; i < articles.length; i++) {
        final a = articles[i];
        final rowIndex = i + 1;

        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 0,
          rowIndex: rowIndex,
        )).value = TextCellValue(a.nom);

        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 1,
          rowIndex: rowIndex,
        )).value = TextCellValue(a.reference ?? '');

        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 2,
          rowIndex: rowIndex,
        )).value = TextCellValue(a.uniteNom ?? '');

        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 3,
          rowIndex: rowIndex,
        )).value = DoubleCellValue(a.prixAchat);

        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 4,
          rowIndex: rowIndex,
        )).value = DoubleCellValue(a.prixVente);
      }

      await _saveAndShare(excel, 'Articles_${categoryName}_ANK');
    } catch (e) {
      throw 'Erreur export : $e';
    }
  }

  /// ✅ Export complet
  static Future<void> exportAllArticlesWithDetails() async {
    try {
      final articlesData = await _db.getArticles();
      final articles = articlesData.map(Article.fromMap).toList();

      if (articles.isEmpty) {
        throw 'Aucun article à exporter';
      }

      final excel = Excel.createExcel();
      final sheet = excel['Articles Complet'];

      final headerStyle = CellStyle(
        fontColorHex: ExcelColor.white,
        horizontalAlign: HorizontalAlign.Center,
        bold: true,
      );

      final headers = [
        'Nom',
        'Référence',
        'Catégorie',
        'Unité',
        'Prix Achat (Ar)',
        'Prix Vente (Ar)',
      ];

      for (int i = 0; i < headers.length; i++) {
        sheet
            .cell(CellIndex.indexByColumnRow(
              columnIndex: i,
              rowIndex: 0,
            ))
          ..value = TextCellValue(headers[i])
          ..cellStyle = headerStyle;
      }

      for (int i = 0; i < articles.length; i++) {
        final a = articles[i];
        final rowIndex = i + 1;

        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 0,
          rowIndex: rowIndex,
        )).value = TextCellValue(a.nom);

        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 1,
          rowIndex: rowIndex,
        )).value = TextCellValue(a.reference ?? '');

        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 2,
          rowIndex: rowIndex,
        )).value = TextCellValue(a.categorieNom ?? '');

        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 3,
          rowIndex: rowIndex,
        )).value = TextCellValue(a.uniteNom ?? '');

        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 4,
          rowIndex: rowIndex,
        )).value = DoubleCellValue(a.prixAchat);

        sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 5,
          rowIndex: rowIndex,
        )).value = DoubleCellValue(a.prixVente);
      }

      await _saveAndShare(excel, 'Articles_Complet_ANK');
    } catch (e) {
      throw 'Erreur export : $e';
    }
  }

  /// ✅ Export des alertes stock (version temporaire compatible modèle actuel)
  static Future<void> exportStockAlerts() async {
    try {
      final articlesData = await _db.getArticles();
      final articles = articlesData.map(Article.fromMap).toList();

      if (articles.isEmpty) {
        throw 'Aucun article à exporter';
      }

      final excel = Excel.createExcel();
      final sheet = excel['Alertes Stock'];

      final headerStyle = CellStyle(
        fontColorHex: ExcelColor.white,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        bold: true,
      );

      final headers = ['Nom', 'Référence', 'Catégorie', 'Unité'];

      for (int i = 0; i < headers.length; i++) {
        final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
        cell.value = TextCellValue(headers[i]);
        cell.cellStyle = headerStyle;
      }

      for (int i = 0; i < articles.length; i++) {
        final a = articles[i];
        final rowIndex = i + 1;

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIndex))
          ..value = TextCellValue(a.nom);

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: rowIndex))
          ..value = TextCellValue(a.reference ?? '');

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: rowIndex))
          ..value = TextCellValue(a.categorieNom ?? '');

        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: rowIndex))
          ..value = TextCellValue(a.uniteNom ?? '');
      }

      await _saveAndShare(excel, 'Alertes_Stock_ANK');
    } catch (e) {
      throw 'Erreur export alertes : $e';
    }
  }

  /// ✅ Sauvegarde + partage
  static Future<void> _saveAndShare(
    Excel excel,
    String fileName,
  ) async {
    try {
      final dir = await getApplicationDocumentsDirectory();

      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-');

      final filePath =
          '${dir.path}/${fileName}_$timestamp.xlsx';

      final file = File(filePath);

      final fileBytes = excel.encode();

      await file.writeAsBytes(fileBytes!);

      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'Export ANK - $fileName',
      );
    } catch (e) {
      throw 'Erreur sauvegarde : $e';
    }
  }
}