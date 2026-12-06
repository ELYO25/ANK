import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/database.dart';
import '../core/theme.dart';
import '../widgets/argon_bottom_nav.dart';
import '../widgets/argon_card.dart';
import '../widgets/argon_drawer.dart';
import '../widgets/signature_pad.dart';

String _ar(num v) =>
    '${NumberFormat('#,##0', 'fr_FR').format(v.abs().round())} Ar';

double _num(String s) =>
    double.tryParse(s.trim().replaceAll(' ', '').replaceAll(',', '.')) ?? 0;

String _moisKey(DateTime d) => DateFormat('yyyy-MM').format(d);

class SalairesScreen extends StatefulWidget {
  const SalairesScreen({super.key});
  @override
  State<SalairesScreen> createState() => _SalairesScreenState();
}

class _SalairesScreenState extends State<SalairesScreen> {
  final _db = DatabaseHelper.instance;
  final _dateFmt = DateFormat('dd/MM/yyyy', 'fr_FR');

  List<Map<String, dynamic>> _employes = [];
  List<Map<String, dynamic>> _paies    = [];
  DateTime _mois   = DateTime(DateTime.now().year, DateTime.now().month);
  bool     _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final emp   = await _db.getEmployes();
    final paies = await _db.getPaiesMois(_moisKey(_mois));
    if (mounted) {
      setState(() { _employes = emp; _paies = paies; _loading = false; });
    }
  }

  Map<String, dynamic>? _paieDe(int empId) {
    for (final p in _paies) {
      if (p['employe_id'] == empId) return p;
    }
    return null;
  }

  // Employés concernés par la paie du mois sélectionné
  List<Map<String, dynamic>> get _employesDuMois {
    final fin = DateTime(_mois.year, _mois.month + 1);
    return _employes.where((e) {
      final d = DateTime.tryParse(e['date_embauche'] as String? ?? '');
      return d == null || d.isBefore(fin);
    }).toList();
  }

  // ───────────────────────── Employés ─────────────────────────
  Future<void> _formEmploye([Map<String, dynamic>? e]) async {
    final nom     = TextEditingController(text: e?['nom'] as String? ?? '');
    final salaire = TextEditingController(
        text: e == null ? '' : (e['salaire'] as num).toStringAsFixed(0));
    DateTime date = DateTime.tryParse(e?['date_embauche'] as String? ?? '') ??
        DateTime.now();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(e == null ? 'Nouvel employé' : 'Modifier l\'employé'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: nom,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
            TextField(
              controller: salaire,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Salaire (Ar)'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.event_rounded),
              label: Text('Embauche : ${_dateFmt.format(date)}'),
              onPressed: () async {
                final d = await showDatePicker(
                  context: ctx,
                  initialDate: date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (d != null) setD(() => date = d);
              },
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Annuler')),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Enregistrer')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    if (nom.text.trim().isEmpty || _num(salaire.text) <= 0) {
      if (mounted) {
        showArgonSnackbar(context, 'Nom et salaire obligatoires', isError: true);
      }
      return;
    }
    final data = {
      'nom': nom.text.trim(),
      'date_embauche': DateFormat('yyyy-MM-dd').format(date),
    };
    if (e == null) {
      await _db.insertEmploye({...data, 'salaire': _num(salaire.text)});
    } else {
      await _db.updateEmploye(e['id'] as int, data);
      final ancien  = (e['salaire'] as num).toDouble();
      final nouveau = _num(salaire.text);
      if (nouveau != ancien) {
        await _db.augmenterSalaire(e['id'] as int, ancien, nouveau);
      }
    }
    _load();
  }

  Future<void> _augmenter(Map<String, dynamic> e) async {
    final ancien = (e['salaire'] as num).toDouble();
    final c = TextEditingController(text: ancien.toStringAsFixed(0));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Salaire de ${e['nom']}'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
              labelText: 'Nouveau salaire (actuel : ${_ar(ancien)})'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Appliquer')),
        ],
      ),
    );
    if (ok != true) return;
    final nouveau = _num(c.text);
    if (nouveau <= 0 || nouveau == ancien) return;
    await _db.augmenterSalaire(e['id'] as int, ancien, nouveau);
    _load();
  }

  Future<void> _avance(Map<String, dynamic> e) async {
    final salaire = (e['salaire'] as num).toDouble();
    final solde   = (e['solde'] as num).toDouble();
    final max     = solde < 0 ? salaire + solde : salaire;
    if (max <= 0) {
      showArgonSnackbar(context,
          'Avance impossible : l\'employé doit déjà ${_ar(solde)}',
          isError: true);
      return;
    }
    final montant = TextEditingController();
    final note    = TextEditingController();
    final pad     = SignaturePadController();
    final sig = await showDialog<List<int>>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
        title: Text('Avance — ${e['nom']}'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: montant,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
                labelText: 'Montant (max ${_ar(max)})'),
          ),
          TextField(
            controller: note,
            decoration: const InputDecoration(labelText: 'Motif (optionnel)'),
          ),
          const SizedBox(height: 12),
          SignaturePad(controller: pad),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: () => setD(pad.effacer),
                child: const Text('Effacer')),
          ),
        ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler')),
          ElevatedButton(
              onPressed: () async {
                final png = await pad.toPng();
                if (png == null) {
                  if (ctx.mounted) {
                    showArgonSnackbar(ctx, 'La signature est obligatoire',
                        isError: true);
                  }
                  return;
                }
                if (ctx.mounted) Navigator.pop(ctx, png);
              },
              child: const Text('Signer et donner')),
        ],
      )),
    );
    if (sig == null) return;
    final m = _num(montant.text);
    if (m <= 0 || m > max) {
      if (mounted) {
        showArgonSnackbar(context,
            'Montant invalide (maximum ${_ar(max)} : un mois de salaire)',
            isError: true);
      }
      return;
    }
    await _db.ajouterAvance(e['id'] as int, m, _moisKey(DateTime.now()),
        note.text.trim().isEmpty ? null : note.text.trim(), sig);
    _load();
  }

  Future<void> _voirCompte(Map<String, dynamic> e) async {
    final lignes = await _db.getCompteEmploye(e['id'] as int);
    final solde  = await _db.getSoldeEmploye(e['id'] as int);
    final hist   = await _db.getHistoriqueSalaire(e['id'] as int);
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(16),
          children: [
            Text('Compte de ${e['nom']}', style: ArgonTextStyles.heading2),
            const SizedBox(height: 6),
            Text(_libelleSolde(solde),
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _couleurSolde(solde))),
            const Divider(height: 24),
            if (lignes.isEmpty)
              const Text('Aucune opération',
                  style: TextStyle(color: ArgonColors.secondary)),
            ...lignes.map((l) {
              final m = (l['montant'] as num).toDouble();
              final d = DateTime.tryParse(l['date_op'] as String? ?? '');
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  l['type'] == 'avance'
                      ? Icons.arrow_circle_up_rounded
                      : l['type'] == 'salaire'
                          ? Icons.work_rounded
                          : Icons.payments_rounded,
                  color: m < 0 ? ArgonColors.danger : ArgonColors.success,
                ),
                title: Text('${_typeLibelle(l['type'] as String)}'
                    '${l['mois'] != null ? ' (${l['mois']})' : ''}'),
                subtitle: Text([
                  if (d != null) _dateFmt.format(d),
                  if ((l['note'] as String?)?.isNotEmpty ?? false)
                    l['note'] as String,
                ].join(' · ')),
                onTap: l['signature'] == null
                    ? null
                    : () => _voirSignature(l, e['nom'] as String),
                trailing: Text('${m < 0 ? '-' : '+'} ${_ar(m)}',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: m < 0
                            ? ArgonColors.danger
                            : ArgonColors.success)),
              );
            }),
            if (hist.isNotEmpty) ...[
              const Divider(height: 24),
              Text('Évolution du salaire', style: ArgonTextStyles.heading3),
              ...hist.map((h) {
                final d = DateTime.tryParse(h['date_modif'] as String? ?? '');
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.trending_up_rounded,
                      color: ArgonColors.primary),
                  title: Text('${_ar(h['ancien_salaire'] as num)} → '
                      '${_ar(h['nouveau_salaire'] as num)}'),
                  subtitle: Text(d == null ? '' : _dateFmt.format(d)),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  String _typeLibelle(String t) => t == 'avance'
      ? 'Avance'
      : t == 'salaire'
          ? 'Salaire dû'
          : 'Salaire remis';

  String _libelleSolde(double s) => s < -0.5
      ? 'L\'employé doit ${_ar(s)}'
      : s > 0.5
          ? 'Salaire non retiré : ${_ar(s)} à remettre'
          : 'Compte à jour';

  Color _couleurSolde(double s) => s < -0.5
      ? ArgonColors.danger
      : s > 0.5
          ? ArgonColors.warning
          : ArgonColors.success;

  Future<void> _supprimer(Map<String, dynamic> e) async {
    final solde = (e['solde'] as num).toDouble();
    final ok = await showArgonConfirm(context,
        title: 'Supprimer ${e['nom']}',
        message: 'Le compte, les paies et les signatures de cet employé '
            'seront effacés définitivement.'
            '${solde.abs() > 0.5 ? '\n\n⚠️ ${_libelleSolde(solde)}' : ''}');
    if (ok != true) return;
    await _db.supprimerEmploye(e['id'] as int);
    _load();
  }

  // ───────────────────────── Paie ─────────────────────────
  Future<void> _signer(Map<String, dynamic> e) async {
    final salaire = (e['salaire'] as num).toDouble();
    final solde   = (e['solde'] as num).toDouble();
    final total   = solde + salaire;
    final aRemettre = total > 0 ? total : 0.0;
    final remis = TextEditingController(text: aRemettre.toStringAsFixed(0));
    final motif = TextEditingController();
    final pad   = SignaturePadController();

    final res = await showDialog<List<int>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Paie ${DateFormat('MMMM yyyy', 'fr_FR').format(_mois)}'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${e['nom']}\nSalaire : ${_ar(salaire)}\n'
                  '${solde == 0 ? '' : '${_libelleSolde(solde)}\n'}'
                  'À remettre : ${_ar(aRemettre)}',
                  style: ArgonTextStyles.body,
                ),
              ),
              TextField(
                controller: remis,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Montant remis (0 si non retiré)'),
              ),
              TextField(
                controller: motif,
                decoration: const InputDecoration(labelText: 'Motif (optionnel)'),
              ),
              const SizedBox(height: 12),
              SignaturePad(controller: pad),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setD(pad.effacer),
                  child: const Text('Effacer'),
                ),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annuler')),
            ElevatedButton(
              onPressed: () async {
                final png = await pad.toPng();
                if (png == null) {
                  if (ctx.mounted) {
                    showArgonSnackbar(ctx, 'La signature est obligatoire',
                        isError: true);
                  }
                  return;
                }
                if (ctx.mounted) Navigator.pop(ctx, png);
              },
              child: const Text('Signer'),
            ),
          ],
        ),
      ),
    );
    if (res == null) return;
    final montant = _num(remis.text).clamp(0, aRemettre).toDouble();
    await _db.signerPaie(
        e['id'] as int, _moisKey(_mois), salaire, montant, res,
        motif.text.trim().isEmpty ? null : motif.text.trim());
    _load();
  }

  void _voirSignature(Map<String, dynamic> paie, String nom) {
    final sig = paie['signature'];
    if (sig == null) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Signature — $nom'),
        content: Image.memory(Uint8List.fromList(List<int>.from(sig as List))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer')),
        ],
      ),
    );
  }

  Future<void> _validerTout() async {
    final ok = await showArgonConfirm(context,
        title: 'Valider la paie',
        message: 'Toutes les paies signées seront validées et inscrites '
            'dans les comptes. Cette action est définitive.',
        confirmLabel: 'Valider',
        confirmColor: ArgonColors.success);
    if (ok != true) return;
    await _db.validerPaiesMois(_moisKey(_mois));
    if (mounted) showArgonSnackbar(context, 'Paie validée', isSuccess: true);
    _load();
  }

  void _changerMois(int delta) {
    setState(() {
      _mois = DateTime(_mois.year, _mois.month + delta);
      _loading = true;
    });
    _load();
  }

  // ───────────────────────── UI ─────────────────────────
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: ArgonColors.background,
        drawer: const ArgonDrawer(currentIndex: 8),
        bottomNavigationBar: const ArgonBottomNav(currentIndex: 0),
        appBar: AppBar(
          title: const Text('Salaires'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: Colors.white,
            tabs: [Tab(text: 'Employés'), Tab(text: 'Paie du mois')],
          ),
        ),
        body: _loading
            ? const ArgonLoading()
            : TabBarView(children: [_ongletEmployes(), _ongletPaie()]),
      ),
    );
  }

  Widget _ongletEmployes() {
    return Stack(children: [
      _employes.isEmpty
          ? ArgonEmptyState(
              icon: Icons.badge_outlined,
              message: 'Aucun employé',
              actionLabel: '+ Nouvel employé',
              onAction: () => _formEmploye(),
            )
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 90),
              itemCount: _employes.length,
              itemBuilder: (_, i) => _carteEmploye(_employes[i]),
            ),
      Positioned(
        right: 16,
        bottom: 16,
        child: FloatingActionButton.extended(
          onPressed: () => _formEmploye(),
          icon: const Icon(Icons.person_add_rounded),
          label: const Text('Employé'),
          backgroundColor: ArgonColors.primary,
          foregroundColor: Colors.white,
        ),
      ),
    ]);
  }

  Widget _carteEmploye(Map<String, dynamic> e) {
    final solde = (e['solde'] as num).toDouble();
    final d = DateTime.tryParse(e['date_embauche'] as String? ?? '');
    return ArgonCard(
      onTap: () => _voirCompte(e),
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        const CircleAvatar(
          backgroundColor: ArgonColors.primary,
          child: Icon(Icons.person_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e['nom'] as String, style: ArgonTextStyles.heading3),
            Text(
                'Embauché le ${d == null ? '-' : _dateFmt.format(d)} · '
                '${_ar(e['salaire'] as num)}',
                style: ArgonTextStyles.caption),
            const SizedBox(height: 4),
            Text(_libelleSolde(solde),
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _couleurSolde(solde))),
          ]),
        ),
        PopupMenuButton<String>(
          onSelected: (v) {
            switch (v) {
              case 'aug':     _augmenter(e);       break;
              case 'avance':  _avance(e);          break;
              case 'compte':  _voirCompte(e);      break;
              case 'edit':    _formEmploye(e);     break;
              case 'delete':  _supprimer(e);       break;
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'aug', child: Text('Augmenter le salaire')),
            PopupMenuItem(value: 'avance', child: Text('Donner une avance')),
            PopupMenuItem(value: 'compte', child: Text('Voir le compte')),
            PopupMenuItem(value: 'edit', child: Text('Modifier (nom, date, salaire)')),
            PopupMenuItem(value: 'delete', child: Text('Supprimer')),
          ],
        ),
      ]),
    );
  }

  Widget _ongletPaie() {
    final liste = _employesDuMois;
    final nbSignes = liste.where((e) {
      final p = _paieDe(e['id'] as int);
      return p != null;
    }).length;
    final tousSignes = liste.isNotEmpty && nbSignes == liste.length;
    final aValider  = _paies.any((p) => p['statut'] == 'signe');

    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(8),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () => _changerMois(-1)),
          Text(DateFormat('MMMM yyyy', 'fr_FR').format(_mois),
              style: ArgonTextStyles.heading2),
          IconButton(
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: () => _changerMois(1)),
        ]),
      ),
      Expanded(
        child: liste.isEmpty
            ? const ArgonEmptyState(
                icon: Icons.badge_outlined,
                message: 'Aucun employé pour ce mois')
            : ListView.builder(
                itemCount: liste.length,
                itemBuilder: (_, i) => _lignePaie(liste[i]),
              ),
      ),
      if (tousSignes && aValider)
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: ArgonColors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('Valider'),
                onPressed: _validerTout,
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _lignePaie(Map<String, dynamic> e) {
    final paie = _paieDe(e['id'] as int);
    final nom  = e['nom'] as String;

    if (paie == null) {
      return ArgonCard(
        padding: const EdgeInsets.all(14),
        onTap: () => _signer(e),
        child: Row(children: [
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(nom, style: ArgonTextStyles.heading3),
              Text('Salaire ${_ar(e['salaire'] as num)}',
                  style: ArgonTextStyles.caption),
            ]),
          ),
          ElevatedButton(
              onPressed: () => _signer(e), child: const Text('Signer')),
        ]),
      );
    }

    final valide = paie['statut'] == 'valide';
    return ArgonCard(
      padding: const EdgeInsets.all(14),
      onTap: () => _voirSignature(paie, nom),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(nom, style: ArgonTextStyles.heading3),
            Text(
                'Salaire ${_ar(paie['salaire'] as num)} · remis '
                '${_ar(paie['montant_remis'] as num)}'
                '${(paie['motif'] as String?)?.isNotEmpty == true ? '\n${paie['motif']}' : ''}',
                style: ArgonTextStyles.caption),
          ]),
        ),
        if (valide)
          const ArgonBadge(label: 'Validé', color: ArgonColors.success)
        else
          Row(mainAxisSize: MainAxisSize.min, children: [
            const ArgonBadge(label: 'Signé', color: ArgonColors.info),
            IconButton(
              tooltip: 'Refaire la signature',
              icon: const Icon(Icons.edit_rounded, size: 18),
              onPressed: () => _signer(e),
            ),
          ]),
      ]),
    );
  }
}
