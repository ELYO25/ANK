import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/database.dart';
import '../models/client.dart';
import '../widgets/argon_card.dart';
import '../widgets/argon_drawer.dart';
import '../widgets/argon_bottom_nav.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});
  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final _db         = DatabaseHelper.instance;
  final _searchCtrl = TextEditingController();
  List<Client> _clients = [];
  bool         _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({String? search}) async {
    setState(() => _loading = true);
    final rows = await _db.getClients(search: search);
    if (mounted) {
      setState(() {
        _clients = rows.map(Client.fromMap).toList();
        _loading = false;
      });
    }
  }

  void _ouvrir([Client? client]) {
    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => _ClientForm(client: client, onSaved: _load),
    );
  }

  // ✅ Ajouter/rembourser crédit
  void _gererCredit(Client client) {
    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => _CreditDialog(client: client, onDone: _load),
    );
  }

  Future<void> _supprimer(Client c) async {
    final ok = await showArgonConfirm(
      context,
      title:   'Supprimer ${c.nom}',
      message: 'Cette action est irréversible.',
    );
    if (ok == true) {
      await _db.deleteClient(c.id!);
      _load();
    }
  }

  double get _totalCredit =>
      _clients.fold(0, (s, c) => s + c.credit);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArgonColors.background,
      drawer:             const ArgonDrawer(currentIndex: 3),
      bottomNavigationBar: const ArgonBottomNav(currentIndex: 3),
      appBar: AppBar(
        title: const Text('Clients'),
        actions: [
          IconButton(
            icon:    const Icon(Icons.add_rounded, color: Colors.white),
            onPressed: () => _ouvrir(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Résumé crédits
          if (_totalCredit > 0)
            ArgonCard(
              gradient: ArgonColors.dangerGradient,
              padding:  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.credit_card_rounded,
                      color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    'Total crédits impayés: ${formatAriaryComplet(_totalCredit)}',
                    style: const TextStyle(
                      color:      Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize:   13,
                    ),
                  ),
                ],
              ),
            ),
          // Recherche
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              onChanged:  (v) => _load(search: v.isEmpty ? null : v),
              decoration: const InputDecoration(
                hintText:   'Rechercher un client...',
                prefixIcon: Icon(Icons.search_rounded,
                    color: ArgonColors.secondary, size: 20),
                isDense:    true,
                filled:     true,
                fillColor:  Colors.white,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('${_clients.length} client(s)',
                style: ArgonTextStyles.label),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const ArgonLoading()
                : _clients.isEmpty
                ? ArgonEmptyState(
              icon:        Icons.people_outline,
              message:     'Aucun client',
              actionLabel: '+ Ajouter',
              onAction:    () => _ouvrir(),
            )
                : ListView.builder(
              padding:     const EdgeInsets.only(bottom: 80),
              itemCount:   _clients.length,
              itemBuilder: (_, i) => _buildTile(_clients[i]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _ouvrir(),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildTile(Client c) {
    return ArgonCard(
      onTap:   () => _ouvrir(c),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          CircleAvatar(
            radius:          24,
            backgroundColor: c.aCredit
                ? ArgonColors.danger.withOpacity(0.12)
                : ArgonColors.primary.withOpacity(0.10),
            child: Text(c.initiales,
                style: TextStyle(
                  color:      c.aCredit ? ArgonColors.danger : ArgonColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize:   14,
                )),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.nom,
                    style: ArgonTextStyles.heading3.copyWith(fontSize: 13)),
                if (c.telephone != null)
                  Text(c.telephone!,
                      style: ArgonTextStyles.caption),
                if (c.aCredit)
                  ArgonBadge(
                    label: 'Crédit: ${formatAriaryComplet(c.credit)}',
                    color: ArgonColors.danger,
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // ✅ Bouton crédit
              GestureDetector(
                onTap: () => _gererCredit(c),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color:        (c.aCredit
                        ? ArgonColors.danger
                        : ArgonColors.success)
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: (c.aCredit
                          ? ArgonColors.danger
                          : ArgonColors.success)
                          .withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        c.aCredit
                            ? Icons.credit_card_rounded
                            : Icons.add_card_rounded,
                        color: c.aCredit
                            ? ArgonColors.danger
                            : ArgonColors.success,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        c.aCredit ? 'Rembourser' : 'Crédit',
                        style: TextStyle(
                          color:      c.aCredit
                              ? ArgonColors.danger
                              : ArgonColors.success,
                          fontSize:   10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => _ouvrir(c),
                    child: const Icon(Icons.edit_rounded,
                        color: ArgonColors.secondary, size: 18),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _supprimer(c),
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
// ✅ DIALOG CRÉDIT CLIENT
// ════════════════════════════════════════════════════════════════
class _CreditDialog extends StatefulWidget {
  final Client       client;
  final VoidCallback onDone;
  const _CreditDialog({required this.client, required this.onDone});

  @override
  State<_CreditDialog> createState() => _CreditDialogState();
}

class _CreditDialogState extends State<_CreditDialog> {
  final _db        = DatabaseHelper.instance;
  final _montCtrl  = TextEditingController();
  bool  _rembourser = true; // true = payer crédit, false = ajouter crédit
  bool  _saving    = false;

  @override
  void dispose() {
    _montCtrl.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    final montant = double.tryParse(_montCtrl.text) ?? 0;
    if (montant <= 0) {
      showArgonSnackbar(context, 'Montant invalide', isError: true);
      return;
    }

    setState(() => _saving = true);

    if (_rembourser) {
      if (montant > widget.client.credit) {
        showArgonSnackbar(
          context,
          'Montant supérieur au crédit (${formatAriaryComplet(widget.client.credit)})',
          isError: true,
        );
        setState(() => _saving = false);
        return;
      }
      await _db.payerCredit(widget.client.id!, montant);
      if (mounted) {
        Navigator.pop(context);
        widget.onDone();
        showArgonSnackbar(
          context,
          '✅ Paiement de ${formatAriaryComplet(montant)} enregistré',
          isSuccess: true,
        );
      }
    } else {
      await _db.ajouterCredit(widget.client.id!, montant);
      if (mounted) {
        Navigator.pop(context);
        widget.onDone();
        showArgonSnackbar(
          context,
          '✅ Crédit de ${formatAriaryComplet(montant)} ajouté',
          isSuccess: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasCredit = widget.client.aCredit;

    return Container(
      decoration: const BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left:   20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius:          20,
                backgroundColor: ArgonColors.primary.withOpacity(0.1),
                child: Text(widget.client.initiales,
                    style: const TextStyle(
                      color:      ArgonColors.primary,
                      fontWeight: FontWeight.w700,
                    )),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.client.nom, style: ArgonTextStyles.heading2),
                    if (hasCredit)
                      Text(
                        'Crédit actuel: ${formatAriaryComplet(widget.client.credit)}',
                        style: const TextStyle(
                          color:    ArgonColors.danger,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon:      const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Choix action
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: hasCredit
                      ? () => setState(() => _rembourser = true)
                      : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color:        _rembourser && hasCredit
                          ? ArgonColors.success.withOpacity(0.1)
                          : Colors.grey.shade100,
                      border: Border.all(
                        color: _rembourser && hasCredit
                            ? ArgonColors.success
                            : Colors.grey.shade300,
                        width: _rembourser && hasCredit ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.payments_rounded,
                            color: hasCredit
                                ? ArgonColors.success
                                : ArgonColors.light,
                            size: 22),
                        const SizedBox(height: 4),
                        Text('Rembourser',
                            style: TextStyle(
                              color:      hasCredit
                                  ? ArgonColors.success
                                  : ArgonColors.light,
                              fontWeight: FontWeight.w600,
                              fontSize:   12,
                            )),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _rembourser = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color:        !_rembourser
                          ? ArgonColors.warning.withOpacity(0.1)
                          : Colors.grey.shade100,
                      border: Border.all(
                        color: !_rembourser
                            ? ArgonColors.warning
                            : Colors.grey.shade300,
                        width: !_rembourser ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.add_card_rounded,
                            color: !_rembourser
                                ? ArgonColors.warning
                                : ArgonColors.secondary,
                            size: 22),
                        const SizedBox(height: 4),
                        Text('Ajouter Crédit',
                            style: TextStyle(
                              color:      !_rembourser
                                  ? ArgonColors.warning
                                  : ArgonColors.secondary,
                              fontWeight: FontWeight.w600,
                              fontSize:   12,
                            )),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          TextField(
            controller:   _montCtrl,
            keyboardType: TextInputType.number,
            autofocus:    true,
            decoration: InputDecoration(
              labelText:  _rembourser
                  ? 'Montant remboursé (Ar)'
                  : 'Montant du crédit (Ar)',
              prefixIcon: Icon(
                _rembourser
                    ? Icons.payments_rounded
                    : Icons.add_card_rounded,
                color: _rembourser ? ArgonColors.success : ArgonColors.warning,
              ),
              suffixText: 'Ar',
              isDense:    true,
            ),
          ),
          const SizedBox(height: 20),

          SizedBox(
            width:  double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _valider,
              style: ElevatedButton.styleFrom(
                backgroundColor: _rembourser
                    ? ArgonColors.success
                    : ArgonColors.warning,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              icon: _saving
                  ? const SizedBox(
                  width: 16, height: 16,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2))
                  : Icon(
                  _rembourser
                      ? Icons.check_circle_rounded
                      : Icons.add_rounded,
                  color: Colors.white),
              label: Text(
                _rembourser ? 'Valider le paiement' : 'Ajouter le crédit',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Formulaire client simple ──────────────────────────────────
class _ClientForm extends StatefulWidget {
  final Client?      client;
  final VoidCallback onSaved;
  const _ClientForm({this.client, required this.onSaved});

  @override
  State<_ClientForm> createState() => _ClientFormState();
}

class _ClientFormState extends State<_ClientForm> {
  final _db      = DatabaseHelper.instance;
  final _formKey = GlobalKey<FormState>();
  final _nomCtrl = TextEditingController();
  final _telCtrl = TextEditingController();
  final _adrCtrl = TextEditingController();
  bool _saving   = false;

  @override
  void initState() {
    super.initState();
    if (widget.client != null) {
      _nomCtrl.text = widget.client!.nom;
      _telCtrl.text = widget.client!.telephone ?? '';
      _adrCtrl.text = widget.client!.adresse   ?? '';
    }
  }

  @override
  void dispose() {
    _nomCtrl.dispose(); _telCtrl.dispose(); _adrCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final data = {
      'nom':       _nomCtrl.text.trim(),
      'telephone': _telCtrl.text.trim().isEmpty ? null : _telCtrl.text.trim(),
      'adresse':   _adrCtrl.text.trim().isEmpty ? null : _adrCtrl.text.trim(),
    };

    if (widget.client == null) {
      await _db.insertClient(data);
    } else {
      await _db.updateClient(widget.client!.id!, data);
    }

    if (mounted) {
      Navigator.pop(context);
      widget.onSaved();
      showArgonSnackbar(
        context,
        widget.client == null ? 'Client ajouté' : 'Client modifié',
        isSuccess: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left:   20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                Text(widget.client == null ? 'Nouveau Client' : 'Modifier',
                    style: ArgonTextStyles.heading2),
                const Spacer(),
                IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context)),
              ]),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nomCtrl,
                validator:  (v) => (v == null || v.isEmpty) ? 'Requis' : null,
                decoration: const InputDecoration(
                    labelText: 'Nom *', isDense: true),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller:   _telCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    labelText: 'Téléphone', isDense: true),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _adrCtrl,
                decoration: const InputDecoration(
                    labelText: 'Adresse', isDense: true),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width:  double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: Text(
                    widget.client == null ? 'Ajouter' : 'Modifier',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}