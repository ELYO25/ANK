import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/excel_export_service.dart';

class ExportMenu extends StatelessWidget {
  final List<Map<String, dynamic>>? categories;
  const ExportMenu({this.categories});

  void _showExportOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Exporter vers Excel',
                style: TextStyle(
                  fontSize:   18,
                  fontWeight: FontWeight.w800,
                  color:      ArgonColors.dark,
                )),
            const SizedBox(height: 16),

            // ✅ Tous les articles
            ListTile(
              leading: const Icon(Icons.file_download_rounded,
                  color: ArgonColors.success),
              title: const Text('Tous les articles'),
              subtitle: const Text('Exporter la base complète'),
              onTap: () async {
                Navigator.pop(context);
                try {
                  await ExcelExportService.exportArticles();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✅ Export réussi !'),
                      backgroundColor: ArgonColors.success,
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('❌ Erreur : $e'),
                      backgroundColor: ArgonColors.danger,
                    ),
                  );
                }
              },
            ),
            const Divider(height: 1),

            // ✅ Alertes stock
            ListTile(
              leading: const Icon(Icons.warning_amber_rounded,
                  color: ArgonColors.danger),
              title: const Text('Alertes stock'),
              subtitle: const Text('Articles en alerte'),
              onTap: () async {
                Navigator.pop(context);
                try {
                  await ExcelExportService.exportStockAlerts();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✅ Export réussi !'),
                      backgroundColor: ArgonColors.success,
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('❌ Erreur : $e'),
                      backgroundColor: ArgonColors.danger,
                    ),
                  );
                }
              },
            ),
            const Divider(height: 1),

            // ✅ Par catégorie (si disponible)
            if (categories != null && categories!.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Text('Par catégorie',
                    style: TextStyle(
                      fontSize:   12,
                      fontWeight: FontWeight.w600,
                      color:      ArgonColors.secondary,
                    )),
              ),
              ...categories!.map((cat) {
                final catId = cat['id'] as int;
                final catName = cat['nom'] as String;
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.category_rounded,
                      color: ArgonColors.info, size: 18),
                  title: Text(catName, style: const TextStyle(fontSize: 13)),
                  onTap: () async {
                    Navigator.pop(context);
                    try {
                      await ExcelExportService.exportArticlesByCategory(
                        catId,
                        catName,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✅ Export réussi !'),
                          backgroundColor: ArgonColors.success,
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('❌ Erreur : $e'),
                          backgroundColor: ArgonColors.danger,
                        ),
                      );
                    }
                  },
                );
              }).toList(),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.download_rounded, color: Colors.white),
      tooltip: 'Exporter',
      onPressed: () => _showExportOptions(context),
    );
  }
}