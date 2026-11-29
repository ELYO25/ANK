import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/database.dart';
import '../models/categorie.dart';
import '../widgets/argon_card.dart';
import '../widgets/argon_drawer.dart';
import '../widgets/argon_bottom_nav.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _db = DatabaseHelper.instance;
  List<Categorie> _categories = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await _db.getCategories();
    final cats = <Categorie>[];
    for (final row in rows) {
      final cat   = Categorie.fromMap(row);
      final uRows = await _db.getUnitesByCategorie(cat.id!);
      cats.add(cat.copyWith(unites: uRows.map(Unite.fromMap).toList()));
    }
    if (mounted) setState(() { _categories = cats; _loading = false; });
  }

  Future<void> _delete(Categorie c) async {
    final ok = await showArgonConfirm(
      context,
      title:   'Supprimer ${c.nom}',
      message: 'Les articles associés perdront leur catégorie.',
    );
    if (ok == true) {
      await _db.deleteCategorie(c.id!);
      if (mounted) {
        showArgonSnackbar(context, 'Catégorie supprimée', isSuccess: true);
      }
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:    ArgonColors.background,
      drawer:             const ArgonDrawer(currentIndex: 2),
      bottomNavigationBar: const ArgonBottomNav(currentIndex: 2),
      appBar: AppBar(
        title: const Text('Catégories & Unités'),
        actions: [
          IconButton(
            icon:      const Icon(Icons.add_rounded),
            onPressed: () => _openForm(),
          ),
        ],
      ),
      body: _loading
          ? const ArgonLoading()
          : _categories.isEmpty
          ? ArgonEmptyState(
        icon:        Icons.category_outlined,
        message:     'Aucune catégorie',
        actionLabel: 'Ajouter',
        onAction:    () => _openForm(),
      )
          : ListView.builder(
        padding:     const EdgeInsets.only(bottom: 80, top: 8),
        itemCount:   _categories.length,
        itemBuilder: (_, i) => _buildTile(_categories[i]),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildTile(Categorie c) {
    return ArgonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  gradient:     ArgonColors.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    c.nom.isNotEmpty ? c.nom[0].toUpperCase() : 'C',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.nom, style: ArgonTextStyles.heading3),
                    if (c.description != null && c.description!.isNotEmpty)
                      Text(c.description!, style: ArgonTextStyles.caption),
                    Text('${c.unites.length} unité(s)',
                        style: ArgonTextStyles.caption
                            .copyWith(color: ArgonColors.primary)),
                  ],
                ),
              ),
              IconButton(
                icon:      const Icon(Icons.edit_rounded,
                    color: ArgonColors.primary, size: 20),
                onPressed: () => _openForm(cat: c),
              ),
              IconButton(
                icon:      const Icon(Icons.delete_rounded,
                    color: ArgonColors.danger, size: 20),
                onPressed: () => _delete(c),
              ),
            ],
          ),
          if (c.unites.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Text('Unités de mesure', style: ArgonTextStyles.label),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6, runSpacing: 6,
              children: c.unites.map((u) => Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color:        ArgonColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: ArgonColors.primary.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      u.nom,
                      style: const TextStyle(
                        color:      ArgonColors.primary,
                        fontSize:   11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    // ✅ Bouton supprimer unité individuelle
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _supprimerUnite(u, c),
                      child: const Icon(Icons.close_rounded,
                          color: ArgonColors.danger, size: 12),
                    ),
                  ],
                ),
              )).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _supprimerUnite(Unite u, Categorie c) async {
    final ok = await showArgonConfirm(
      context,
      title:   'Supprimer l\'unité ${u.nom}',
      message: 'Les articles utilisant cette unité seront affectés.',
    );
    if (ok == true) {
      await _db.deleteUnite(u.id!);
      _load();
    }
  }

  void _openForm({Categorie? cat}) {
    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => _CategorieForm(cat: cat, onSaved: _load),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// FORMULAIRE CATÉGORIE
// ════════════════════════════════════════════════════════════════
class _CategorieForm extends StatefulWidget {
  final Categorie?   cat;
  final VoidCallback onSaved;
  const _CategorieForm({this.cat, required this.onSaved});
  @override
  State<_CategorieForm> createState() => _CategorieFormState();
}

class _CategorieFormState extends State<_CategorieForm> {
  final _db      = DatabaseHelper.instance;
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nom;
  late TextEditingController _desc;
  final List<_UniteEntry> _unites = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nom  = TextEditingController(text: widget.cat?.nom         ?? '');
    _desc = TextEditingController(text: widget.cat?.description ?? '');
    for (final u in widget.cat?.unites ?? []) {
      _unites.add(_UniteEntry(
        id:   u.id,
        nom:  TextEditingController(text: u.nom),
        prix: TextEditingController(
            text: u.prixVente.toStringAsFixed(0)),
      ));
    }
  }

  @override
  void dispose() {
    _nom.dispose(); _desc.dispose();
    for (final u in _unites) { u.nom.dispose(); u.prix.dispose(); }
    super.dispose();
  }

  void _addUnite() {
    setState(() => _unites.add(_UniteEntry(
      nom:  TextEditingController(),
      prix: TextEditingController(text: '0'),
    )));
  }

  Future<void> _removeUnite(int i) async {
    final u = _unites[i];
    if (u.id != null) await _db.deleteUnite(u.id!);
    setState(() => _unites.removeAt(i));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final nomCategorie = _nom.text.trim();

    // ✅ Vérifier doublon de catégorie avant de créer
    int catId;
    if (widget.cat?.id != null) {
      await _db.updateCategorie(widget.cat!.id!, {
        'nom': nomCategorie, 'description': _desc.text.trim(),
      });
      catId = widget.cat!.id!;
    } else {
      // Chercher si catégorie existe déjà
      final existantes = await _db.getCategories();
      final existante  = existantes.where(
            (c) => (c['nom'] as String).toLowerCase() ==
            nomCategorie.toLowerCase(),
      );
      if (existante.isNotEmpty) {
        catId = existante.first['id'] as int;
        await _db.updateCategorie(catId, {
          'nom': nomCategorie, 'description': _desc.text.trim(),
        });
      } else {
        catId = await _db.insertCategorie({
          'nom': nomCategorie, 'description': _desc.text.trim(),
        });
      }
    }

    // ✅ Ajouter les unités en vérifiant les doublons
    final unitesExistantes = await _db.getUnites();
    for (final u in _unites) {
      final nomUnite = u.nom.text.trim();
      if (nomUnite.isEmpty) continue;

      final data = {
        'categorie_id': catId,
        'nom':          nomUnite,
        'prix':         double.tryParse(u.prix.text) ?? 0,
      };

      if (u.id != null) {
        // Mise à jour unité existante
        await _db.updateUnite(u.id!, data);
      } else {
        // ✅ Vérifier si l'unité existe déjà (même nom, insensible à la casse)
        final doublon = unitesExistantes.where(
              (ue) => (ue['nom'] as String).toLowerCase() ==
              nomUnite.toLowerCase(),
        );
        if (doublon.isEmpty) {
          await _db.insertUnite(data);
        }
        // Si doublon → on ne recrée pas
      }
    }

    if (mounted) {
      Navigator.pop(context);
      showArgonSnackbar(
        context,
        widget.cat == null ? 'Catégorie ajoutée' : 'Catégorie modifiée',
        isSuccess: true,
      );
      widget.onSaved();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize:     0.95,
      minChildSize:     0.5,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40, height: 4,
              decoration: BoxDecoration(
                color:        ArgonColors.light,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Text(
                    widget.cat == null
                        ? 'Nouvelle Catégorie'
                        : 'Modifier Catégorie',
                    style: ArgonTextStyles.heading2,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler'),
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
                    // Nom catégorie
                    TextFormField(
                      controller:         _nom,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) => v!.isEmpty ? 'Champ requis' : null,
                      decoration: const InputDecoration(
                        labelText:  'Nom de la catégorie *',
                        prefixIcon: Icon(Icons.category_rounded,
                            color: ArgonColors.secondary),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Description
                    TextFormField(
                      controller: _desc,
                      decoration: const InputDecoration(
                        labelText:  'Description',
                        prefixIcon: Icon(Icons.notes_rounded,
                            color: ArgonColors.secondary),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Unités ────────────────────────────────
                    Row(
                      children: [
                        Text('Unités de mesure',
                            style: ArgonTextStyles.heading3),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _addUnite,
                          icon:  const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Ajouter'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // ✅ Info anti-doublon
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color:        ArgonColors.primary.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline_rounded,
                              color: ArgonColors.primary, size: 12),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Les unités avec le même nom ne seront pas dupliquées.',
                              style: TextStyle(
                                  color: ArgonColors.primary, fontSize: 10),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    ..._unites.asMap().entries.map((e) {
                      final i = e.key;
                      final u = e.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller:         u.nom,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  labelText: 'Nom (ex: KG, Litre...)',
                                  isDense:   true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon:      const Icon(
                                  Icons.remove_circle_rounded,
                                  color: ArgonColors.danger),
                              onPressed: () => _removeUnite(i),
                            ),
                          ],
                        ),
                      );
                    }),

                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity, height: 50,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const CircularProgressIndicator(
                            color: Colors.white)
                            : Text(
                            widget.cat == null ? 'Ajouter' : 'Modifier',
                            style: const TextStyle(fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UniteEntry {
  final int? id;
  final TextEditingController nom;
  final TextEditingController prix;
  _UniteEntry({this.id, required this.nom, required this.prix});
}