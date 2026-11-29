import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../core/database.dart';
import '../models/article.dart';
import '../widgets/argon_card.dart';
import '../widgets/argon_drawer.dart';
import '../widgets/argon_bottom_nav.dart';
import '../services/excel_import_service.dart';
import '../services/excel_export_service.dart';
import 'conditionnements_screen.dart';

class ArticlesScreen extends StatefulWidget {
  const ArticlesScreen({super.key});
  @override
  State<ArticlesScreen> createState() => _ArticlesScreenState();
}

class _ArticlesScreenState extends State<ArticlesScreen> {
  final _db         = DatabaseHelper.instance;
  final _searchCtrl = TextEditingController();
  List<Article> _articles = [];
  List<Map<String, dynamic>> _categories = [];
  bool          _loading  = true;

  @override
  void initState() {
    super.initState();
    _load();
    _loadCategories();
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  // ✅ Optimisé avec gestion d'erreur
  Future<void> _load({String? search}) async {
    setState(() => _loading = true);
    try {
      final rows = await _db.getArticles(search: search);
      if (mounted) {
        setState(() {
          _articles = rows.map(Article.fromMap).toList();
          _loading  = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showArgonSnackbar(context, 'Erreur: $e', isError: true);
      }
    }
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await _db.getCategories();
      if (mounted) {
        setState(() => _categories = cats);
      }
    } catch (e) {
      if (mounted) {
        showArgonSnackbar(context, 'Erreur catégories: $e', isError: true);
      }
    }
  }

  void _voirImage(BuildContext context, String path) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => _FullScreenImage(imagePath: path)));
  }

  void _ouvrirFormulaire([Article? article]) {
    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => _ArticleForm(article: article, onSaved: _load),
    );
  }

  void _ouvrirImport() {
    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        maxChildSize:     0.95,
        builder: (_, ctrl) => Container(
          decoration: const BoxDecoration(
            color:        Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SingleChildScrollView(
            controller: ctrl,
            child: ExcelImportWidget(onImported: _load),
          ),
        ),
      ),
    );
  }

void _showExportOptions() {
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
                if (mounted) {
                  showArgonSnackbar(
                    context,
                    '✅ Export réussi !',
                    isSuccess: true,
                  );
                }
              } catch (e) {
                if (mounted) {
                  showArgonSnackbar(context, '❌ Erreur : $e', isError: true);
                }
              }
            },
          ),
          const Divider(height: 1),

          // ✅ Export complet
          ListTile(
            leading: const Icon(Icons.table_chart_rounded,
                color: ArgonColors.warning),
            title: const Text('Export complet'),
            subtitle: const Text('Tous les détails'),
            onTap: () async {
              Navigator.pop(context);
              try {
                await ExcelExportService.exportAllArticlesWithDetails();
                if (mounted) {
                  showArgonSnackbar(
                    context,
                    '✅ Export réussi !',
                    isSuccess: true,
                  );
                }
              } catch (e) {
                if (mounted) {
                  showArgonSnackbar(context, '❌ Erreur : $e', isError: true);
                }
              }
            },
          ),

          // ✅ Par catégorie
          if (_categories.isNotEmpty) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: Text('Par catégorie',
                  style: TextStyle(
                    fontSize:   12,
                    fontWeight: FontWeight.w600,
                    color:      ArgonColors.secondary,
                  )),
            ),
            ...(_categories.take(5).map((cat) {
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
                    if (mounted) {
                      showArgonSnackbar(
                        context,
                        '✅ Export réussi !',
                        isSuccess: true,
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      showArgonSnackbar(
                        context,
                        '❌ Erreur : $e',
                        isError: true,
                      );
                    }
                  }
                },
              );
            }).toList()),
          ],
        ],
      ),
    ),
  );
}

  void _ouvrirConditionnements(Article a) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConditionnementScreen(
          articleId:  a.id!,
          articleNom: a.nom,
          uniteBase:  a.uniteNom ?? 'unité',
        ),
      ),
    ).then((_) => _load());
  }

  Future<void> _supprimer(Article a) async {
    final ok = await showArgonConfirm(
      context,
      title:   'Supprimer ${a.nom}',
      message: 'Cette action est irréversible.',
    );
    if (ok == true) {
      await _db.deleteArticle(a.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:     ArgonColors.background,
      drawer:              const ArgonDrawer(currentIndex: 1),
      bottomNavigationBar: const ArgonBottomNav(currentIndex: 1),
      appBar: AppBar(
        title: const Text('Articles'),
        actions: [
          // ✅ Bouton d'export
          IconButton(
            icon:      const Icon(Icons.download_rounded, color: Colors.white),
            tooltip:   'Exporter vers Excel',
            onPressed: _showExportOptions,
          ),
          // ✅ Bouton d'import
          IconButton(
            icon:      const Icon(Icons.upload_file_rounded, color: Colors.white),
            tooltip:   'Importer depuis Excel',
            onPressed: _ouvrirImport,
          ),
          // ✅ Ajouter
          IconButton(
            icon:      const Icon(Icons.add_rounded, color: Colors.white),
            onPressed: () => _ouvrirFormulaire(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              onChanged:  (v) => _load(search: v.isEmpty ? null : v),
              decoration: const InputDecoration(
                hintText:   'Rechercher un article...',
                prefixIcon: Icon(Icons.search_rounded,
                    color: ArgonColors.secondary, size: 20),
                isDense:   true,
                filled:    true,
                fillColor: Colors.white,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text('${_articles.length} article(s)',
                    style: ArgonTextStyles.label),
                const Spacer(),
                GestureDetector(
                  onTap: _ouvrirImport,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color:        ArgonColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: ArgonColors.success.withValues(alpha: 0.3)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.upload_file_rounded,
                            color: ArgonColors.success, size: 14),
                        SizedBox(width: 4),
                        Text('Import Excel',
                            style: TextStyle(
                              color:      ArgonColors.success,
                              fontSize:   11,
                              fontWeight: FontWeight.w600,
                            )),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const ArgonLoading()
                : _articles.isEmpty
                    ? ArgonEmptyState(
                        icon:        Icons.inventory_2_outlined,
                        message:     'Aucun article\nAjoutez-en ou importez depuis Excel',
                        actionLabel: '+ Ajouter',
                        onAction:    () => _ouvrirFormulaire(),
                      )
                    : ListView.builder(
                        padding:     const EdgeInsets.only(bottom: 80),
                        itemCount:   _articles.length,
                        itemBuilder: (_, i) => _buildTile(_articles[i]),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _ouvrirFormulaire(),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildTile(Article a) {
    return ArgonCard(
      onTap:   () => _ouvrirFormulaire(a),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          // Photo
          GestureDetector(
            onTap: a.photo != null ? () => _voirImage(context, a.photo!) : null,
            child: Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                color:        ArgonColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: a.photo != null
                      ? ArgonColors.primary.withValues(alpha: 0.3)
                      : Colors.transparent,
                ),
              ),
              child: a.photo != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: Image.file(
                        File(a.photo!),
                        fit:          BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.inventory_2_rounded,
                          color: ArgonColors.primary, size: 26,
                        ),
                      ),
                    )
                  : const Icon(Icons.inventory_2_rounded,
                      color: ArgonColors.primary, size: 26),
            ),
          ),
          const SizedBox(width: 12),
          // Infos
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.nom,
                    style: ArgonTextStyles.heading3.copyWith(fontSize: 13)),
                if (a.reference != null)
                  Text('Réf: ${a.reference}', style: ArgonTextStyles.caption),
                if (a.categorieNom != null || a.uniteNom != null)
                  Text(
                    [
                      if (a.categorieNom != null) a.categorieNom!,
                      if (a.uniteNom != null) a.uniteNom!,
                    ].join(' · '),
                    style: ArgonTextStyles.caption
                        .copyWith(color: ArgonColors.primary),
                  ),
              ],
            ),
          ),
          // Prix + actions
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${a.prixVente.toStringAsFixed(0)} Ar',
                style: const TextStyle(
                  color:      ArgonColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize:   13,
                ),
              ),
              if (a.prixAchat > 0)
                Text(
                  'PA: ${a.prixAchat.toStringAsFixed(0)} Ar',
                  style: const TextStyle(
                      color: ArgonColors.secondary, fontSize: 10),
                ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Tooltip(
                    message: 'Conditionnements',
                    child: GestureDetector(
                      onTap: () => _ouvrirConditionnements(a),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color:        ArgonColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.layers_rounded,
                            color: ArgonColors.primary, size: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => _ouvrirFormulaire(a),
                    child: const Icon(Icons.edit_rounded,
                        color: ArgonColors.secondary, size: 18),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _supprimer(a),
                    child: const Icon(Icons.delete_rounded,
                        color: ArgonColors.danger, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// FORMULAIRE ARTICLE — ✅ Sans champs stock/seuil
// ════════════════════════════════════════════════════════════════
class _ArticleForm extends StatefulWidget {
  final Article?     article;
  final VoidCallback onSaved;
  const _ArticleForm({this.article, required this.onSaved});

  @override
  State<_ArticleForm> createState() => _ArticleFormState();
}

class _ArticleFormState extends State<_ArticleForm> {
  final _db      = DatabaseHelper.instance;
  final _formKey = GlobalKey<FormState>();
  final _nomCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _paxCtrl = TextEditingController();
  final _pvCtrl  = TextEditingController();

  String? _photoPath;
  bool    _saving = false;

  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _unites     = [];
  int? _selectedCategorieId;
  int? _selectedUniteId;

  @override
  void initState() {
    super.initState();
    _loadCategoriesEtUnites();
    if (widget.article != null) {
      final a = widget.article!;
      _nomCtrl.text        = a.nom;
      _refCtrl.text        = a.reference ?? '';
      _paxCtrl.text        = a.prixAchat.toStringAsFixed(0);
      _pvCtrl.text         = a.prixVente.toStringAsFixed(0);
      _photoPath           = a.photo;
      _selectedCategorieId = a.categorieId;
      _selectedUniteId     = a.uniteId;
    } else {
      _pvCtrl.text  = '0';
      _paxCtrl.text = '0';
    }
  }

  Future<void> _loadCategoriesEtUnites() async {
    final cats    = await _db.getCategories();
    final allUnits = await _db.getUnites();
    final seen    = <String>{};
    final units   = <Map<String, dynamic>>[];
    for (final u in allUnits) {
      final key = (u['nom'] as String).toLowerCase().trim();
      if (seen.add(key)) units.add(u);
    }
    if (mounted) {
      setState(() {
        _categories = cats;
        _unites     = units;
      });
    }
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _refCtrl.dispose();
    _paxCtrl.dispose();
    _pvCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: source, imageQuality: 70, maxWidth: 800);
    if (picked != null) setState(() => _photoPath = picked.path);
  }

  Future<void> _creerCategorie() async {
    final ctrl = TextEditingController();
    final ok   = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title:   const Text('Nouvelle catégorie'),
        content: TextField(
          controller: ctrl,
          autofocus:  true,
          decoration: const InputDecoration(
              hintText: 'Nom de la catégorie', isDense: true),
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: ArgonColors.primary),
            child: const Text('Créer',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      final nom      = ctrl.text.trim();
      final existing = _categories.where(
              (c) => (c['nom'] as String).toLowerCase() == nom.toLowerCase());
      if (existing.isNotEmpty) {
        setState(() => _selectedCategorieId = existing.first['id'] as int);
        if (mounted) {
          showArgonSnackbar(context, 'Catégorie "$nom" déjà existante — sélectionnée');
        }
        return;
      }
      final id = await _db.insertCategorie({'nom': nom});
      await _loadCategoriesEtUnites();
      setState(() => _selectedCategorieId = id);
    }
  }

  Future<void> _creerUnite() async {
    final ctrl = TextEditingController();
    final ok   = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title:   const Text('Nouvelle unité'),
        content: TextField(
          controller: ctrl,
          autofocus:  true,
          decoration: const InputDecoration(
              hintText: 'Ex: KG, Litre, Pièce, Boite...', isDense: true),
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: ArgonColors.primary),
            child: const Text('Créer',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      final nom      = ctrl.text.trim();
      final existing = _unites.where(
              (u) => (u['nom'] as String).toLowerCase() == nom.toLowerCase());
      if (existing.isNotEmpty) {
        setState(() => _selectedUniteId = existing.first['id'] as int);
        if (mounted) {
          showArgonSnackbar(context, 'Unité "$nom" déjà existante — sélectionnée');
        }
        return;
      }
      final id = await _db.insertUnite({
        'nom':          nom,
        'categorie_id': _selectedCategorieId,
      });
      await _loadCategoriesEtUnites();
      setState(() => _selectedUniteId = id);
    }
  }

  // ✅ Optimisé avec try-catch
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final data = {
        'nom':          _nomCtrl.text.trim(),
        'reference':    _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
        'categorie_id': _selectedCategorieId,
        'unite_id':     _selectedUniteId,
        'prix_achat':   double.tryParse(_paxCtrl.text) ?? 0,
        'prix_vente':   double.tryParse(_pvCtrl.text)  ?? 0,
        'photo':        _photoPath,
      };

      if (widget.article == null) {
        await _db.insertArticle(data);
      } else {
        await _db.updateArticle(widget.article!.id!, data);
      }

      if (mounted) {
        Navigator.pop(context);
        widget.onSaved();
        showArgonSnackbar(
          context,
          widget.article == null
              ? 'Article ajouté avec succès'
              : 'Article modifié avec succès',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showArgonSnackbar(context, 'Erreur: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.article != null;
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      maxChildSize:     0.97,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 40, height: 4,
              decoration: BoxDecoration(
                color:        ArgonColors.light,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Text(isEdit ? 'Modifier Article' : 'Nouvel Article',
                      style: ArgonTextStyles.heading2),
                  const Spacer(),
                  IconButton(
                    icon:      const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  controller: ctrl,
                  padding:    const EdgeInsets.all(20),
                  children: [

                    // ── Photo ──────────────────────────────────
                    Center(
                      child: GestureDetector(
                        onTap: _showImageOptions,
                        child: Container(
                          width: 100, height: 100,
                          decoration: BoxDecoration(
                            color: ArgonColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: ArgonColors.primary.withValues(alpha: 0.3)),
                          ),
                          child: _photoPath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(15),
                                  child: Image.file(File(_photoPath!),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                          Icons.camera_alt_rounded,
                                          color: ArgonColors.primary, size: 36)),
                                )
                              : const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.camera_alt_rounded,
                                        color: ArgonColors.primary, size: 28),
                                    SizedBox(height: 4),
                                    Text('Ajouter photo',
                                        style: TextStyle(
                                            color: ArgonColors.primary,
                                            fontSize: 11)),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    _field(_nomCtrl, 'Nom de l\'article *', required: true),
                    _field(_refCtrl, 'Référence'),

                    // ── Catégorie ──────────────────────────────
                    _sectionLabel('Catégorie'),
                    const SizedBox(height: 6),
                    _dropdownRow(
                      value:     _selectedCategorieId,
                      hint:      'Sélectionner...',
                      items:     _categories,
                      onChanged: (v) => setState(() => _selectedCategorieId = v),
                      onAdd:     _creerCategorie,
                      addColor:  ArgonColors.primary,
                    ),
                    const SizedBox(height: 14),

                    // ── Unité ──────────────────────────────────
                    _sectionLabel('Unité de vente'),
                    const SizedBox(height: 6),
                    _dropdownRow(
                      value:     _selectedUniteId,
                      hint:      'Ex: KG, Litre, Pièce...',
                      items:     _unites,
                      onChanged: (v) => setState(() => _selectedUniteId = v),
                      onAdd:     _creerUnite,
                      addColor:  ArgonColors.success,
                    ),
                    const SizedBox(height: 14),

                    _field(_pvCtrl, 'Prix de vente (Ar) *',
                        required: true, type: TextInputType.number),
                    _field(_paxCtrl, 'Prix d\'achat (Ar)',
                        type: TextInputType.number),

                    // ── Conditionnements (édition seulement) ──
                    if (isEdit) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ConditionnementScreen(
                                articleId:  widget.article!.id!,
                                articleNom: widget.article!.nom,
                                uniteBase:  widget.article!.uniteNom ?? 'unité',
                              ),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          side:  const BorderSide(color: ArgonColors.primary),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        icon:  const Icon(Icons.layers_rounded,
                            color: ArgonColors.primary, size: 18),
                        label: const Text('⚙️ Gérer les conditionnements',
                            style: TextStyle(color: ArgonColors.primary)),
                      ),
                    ],

                    const SizedBox(height: 16),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2)
                            : Text(isEdit ? 'Modifier' : 'Ajouter',
                                style: const TextStyle(fontSize: 15)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dropdownRow({
    required int?                       value,
    required String                     hint,
    required List<Map<String, dynamic>> items,
    required ValueChanged<int?>         onChanged,
    required VoidCallback               onAdd,
    required Color                      addColor,
  }) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border:       Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int?>(
                value:      value,
                isExpanded: true,
                hint: Text(hint,
                    style: const TextStyle(
                        color: ArgonColors.secondary, fontSize: 13)),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('— Aucune —',
                        style: TextStyle(
                            color: ArgonColors.secondary, fontSize: 13)),
                  ),
                  ...items.map((c) => DropdownMenuItem<int?>(
                    value: c['id'] as int,
                    child: Text(c['nom'] as String,
                        style: const TextStyle(fontSize: 13)),
                  )),
                ],
                onChanged: onChanged,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onAdd,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color:        addColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border:       Border.all(color: addColor.withValues(alpha: 0.3)),
            ),
            child: Icon(Icons.add_rounded, color: addColor, size: 20),
          ),
        ),
      ],
    );
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded,
                  color: ArgonColors.primary),
              title:   const Text('Prendre une photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded,
                  color: ArgonColors.success),
              title: const Text('Choisir depuis la galerie'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            if (_photoPath != null)
              ListTile(
                leading: const Icon(Icons.delete_rounded,
                    color: ArgonColors.danger),
                title: const Text('Supprimer la photo'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _photoPath = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) => Text(
    label,
    style: const TextStyle(
      fontSize:   12,
      fontWeight: FontWeight.w600,
      color:      ArgonColors.secondary,
    ),
  );

  Widget _field(
    TextEditingController ctrl,
    String label, {
    bool          required = false,
    TextInputType type     = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller:   ctrl,
        keyboardType: type,
        validator:    required
            ? (v) => (v == null || v.isEmpty) ? 'Champ requis' : null
            : null,
        decoration: InputDecoration(labelText: label, isDense: true),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// VISIONNEUSE IMAGE
// ════════════════════════════════════════════════════════════════
class _FullScreenImage extends StatelessWidget {
  final String imagePath;
  const _FullScreenImage({required this.imagePath});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title:           const Text('Photo'),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: Image.file(
            File(imagePath),
            fit:          BoxFit.contain,
            errorBuilder: (_, __, ___) => const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.broken_image_rounded,
                    color: Colors.white54, size: 64),
                SizedBox(height: 12),
                Text('Image introuvable',
                    style: TextStyle(color: Colors.white54)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}