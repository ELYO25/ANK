import 'package:flutter/material.dart';
import '../core/database.dart';
import '../core/theme.dart';

class ConditionnementScreen extends StatefulWidget {
  final int    articleId;
  final String articleNom;
  final String uniteBase; // "KG", "Litre", "Pièce"...

  const ConditionnementScreen({
    super.key,
    required this.articleId,
    required this.articleNom,
    required this.uniteBase,
  });

  @override
  State<ConditionnementScreen> createState() => _ConditionnementScreenState();
}

class _ConditionnementScreenState extends State<ConditionnementScreen> {
  final _db   = DatabaseHelper.instance;
  List<Map<String, dynamic>> _conditionnements = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await _db.getConditionnements(widget.articleId);
    setState(() => _conditionnements = data);
  }

  void _ajouter() => _showForm();
  void _modifier(Map<String, dynamic> c) => _showForm(existing: c);

  void _showForm({Map<String, dynamic>? existing}) {
    final nomCtrl     = TextEditingController(text: existing?['nom'] ?? '');
    final facteurCtrl = TextEditingController(
        text: existing?['facteur']?.toString() ?? '1');
    final prixCtrl    = TextEditingController(
        text: existing?['prix_vente']?.toString() ?? '0');
    bool estDefaut    = (existing?['est_defaut'] ?? 0) == 1;

    showModalBottomSheet(
      context:    context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20,
              MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null
                    ? 'Ajouter un conditionnement'
                    : 'Modifier le conditionnement',
                style: const TextStyle(
                    fontSize:   16,
                    fontWeight: FontWeight.w700,
                    color:      ArgonColors.dark),
              ),
              const SizedBox(height: 16),

              // Nom du conditionnement
              TextField(
                controller: nomCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nom (ex: Sac, Boite, Carton, KG)',
                  isDense:   true,
                ),
              ),
              const SizedBox(height: 12),

              // Facteur de conversion
              TextField(
                controller:   facteurCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Facteur (1 Sac = ? ${widget.uniteBase})',
                  helperText:
                  'Ex: 1 Sac = 50 ${widget.uniteBase} → facteur = 50',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),

              // Prix de vente
              TextField(
                controller:   prixCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText:  'Prix de vente (AR)',
                  suffixText: 'AR',
                  isDense:    true,
                ),
              ),
              const SizedBox(height: 12),

              // Par défaut
              Row(
                children: [
                  Switch(
                    value:    estDefaut,
                    onChanged: (v) => setModal(() => estDefaut = v),
                    activeColor: ArgonColors.primary,
                  ),
                  const Text('Conditionnement par défaut à la vente'),
                ],
              ),
              const SizedBox(height: 16),

              // Résumé conversion
              if (facteurCtrl.text.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color:        ArgonColors.primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border:       Border.all(
                        color: ArgonColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    '✅ 1 ${nomCtrl.text.isEmpty ? "conditionnement" : nomCtrl.text}'
                        ' = ${facteurCtrl.text} ${widget.uniteBase}\n'
                        'Vendre 3 ${nomCtrl.text.isEmpty ? "unités" : nomCtrl.text}'
                        ' → déduire ${(double.tryParse(facteurCtrl.text) ?? 1) * 3}'
                        ' ${widget.uniteBase} du stock',
                    style: const TextStyle(
                        color:    ArgonColors.primary,
                        fontSize: 12),
                  ),
                ),

              const SizedBox(height: 16),
              SizedBox(
                width:  double.infinity,
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ArgonColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () async {
                    final data = {
                      'article_id': widget.articleId,
                      'nom':        nomCtrl.text.trim(),
                      'facteur':    double.tryParse(facteurCtrl.text) ?? 1,
                      'prix_vente': double.tryParse(prixCtrl.text)    ?? 0,
                      'est_defaut': estDefaut ? 1 : 0,
                    };
                    if (existing != null) {
                      await _db.updateConditionnement(existing['id'], data);
                    } else {
                      await _db.insertConditionnement(data);
                    }
                    if (mounted) Navigator.pop(context);
                    _load();
                  },
                  child: Text(
                    existing == null ? 'Ajouter' : 'Modifier',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArgonColors.background,
      appBar: AppBar(
        title: Text('Conditionnements — ${widget.articleNom}'),
        actions: [
          IconButton(
            icon:      const Icon(Icons.add_rounded, color: Colors.white),
            onPressed: _ajouter,
          ),
        ],
      ),
      body: Column(
        children: [
          // Info unité de base
          Container(
            width:   double.infinity,
            margin:  const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color:        ArgonColors.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
              border:       Border.all(
                  color: ArgonColors.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_rounded,
                    color: ArgonColors.primary, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Le stock de "${widget.articleNom}" est géré en'
                        ' ${widget.uniteBase}.\n'
                        'Chaque conditionnement se convertit automatiquement en'
                        ' ${widget.uniteBase} lors d\'une vente.',
                    style: const TextStyle(
                        color: ArgonColors.primary, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),

          // Liste
          Expanded(
            child: _conditionnements.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.inventory_2_outlined,
                      size: 48, color: ArgonColors.light),
                  const SizedBox(height: 12),
                  const Text('Aucun conditionnement',
                      style: TextStyle(color: ArgonColors.secondary)),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: _ajouter,
                    icon:  const Icon(Icons.add_rounded,
                        color: Colors.white, size: 16),
                    label: const Text('Ajouter',
                        style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: ArgonColors.primary),
                  ),
                ],
              ),
            )
                : ListView.separated(
              padding:          const EdgeInsets.all(12),
              itemCount:        _conditionnements.length,
              separatorBuilder: (_, __) =>
              const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final c = _conditionnements[i];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color:        Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: c['est_defaut'] == 1
                          ? ArgonColors.primary
                          : Colors.grey.shade200,
                      width: c['est_defaut'] == 1 ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Icône
                      Container(
                        width:  42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: ArgonColors.primary
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.inventory_2_rounded,
                            color: ArgonColors.primary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      // Infos
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(c['nom'],
                                    style: const TextStyle(
                                      fontSize:   14,
                                      fontWeight: FontWeight.w600,
                                      color:      ArgonColors.dark,
                                    )),
                                if (c['est_defaut'] == 1) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: ArgonColors.primary,
                                      borderRadius:
                                      BorderRadius.circular(4),
                                    ),
                                    child: const Text('Défaut',
                                        style: TextStyle(
                                            color:    Colors.white,
                                            fontSize: 9)),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '1 ${c['nom']} = ${c['facteur']} ${widget.uniteBase}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color:    ArgonColors.secondary),
                            ),
                            Text(
                              'Prix: ${c['prix_vente'].toStringAsFixed(0)} AR',
                              style: const TextStyle(
                                  fontSize:   12,
                                  color:      ArgonColors.primary,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      // Actions
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_rounded,
                                color: ArgonColors.primary, size: 18),
                            onPressed: () => _modifier(c),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_rounded,
                                color: ArgonColors.danger, size: 18),
                            onPressed: () async {
                              await _db.deleteConditionnement(c['id']);
                              _load();
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:   _ajouter,
        backgroundColor: ArgonColors.primary,
        icon:  const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Nouveau conditionnement',
            style: TextStyle(color: Colors.white)),
      ),
    );
  }
}