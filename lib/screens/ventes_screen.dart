import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/theme.dart';
import '../core/database.dart';
import '../models/article.dart';
import '../models/client.dart';
import '../models/vente.dart';
import '../widgets/argon_card.dart';
import '../widgets/argon_drawer.dart';
import '../widgets/argon_bottom_nav.dart';
import '../widgets/facture_suite_pdf.dart';
import '../widgets/facture_article_pdf.dart';
import '../services/panier_service.dart';
import '../services/entreprise_service.dart';

class VentesScreen extends StatefulWidget {
  const VentesScreen({super.key});
  @override
  State<VentesScreen> createState() => _VentesScreenState();
}

class _VentesScreenState extends State<VentesScreen> {
  final _db = DatabaseHelper.instance;
  List<Article> _articles = [];
  List<Client> _clients = [];
  final List<_PanierLigne> _panier = [];

  int? _indexEnEdition;
  Article? _selectedArticle;
  final _qteCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _clientCtrl = TextEditingController();
  final _commandeParCtrl = TextEditingController();
  List<Article> _filtered = [];
  List<Client> _filteredClients = [];
  bool _showSearch = false;
  bool _showClientSearch = false;

  Client? _client;
  String _modePaiement = 'especes';
  bool _avecNifstat = false;
  String _nif = '';
  String _stat = '';
  double _remise = 0;
  bool _loading = true;
  bool _saving = false;
  int _numFacture = 1;
  int? _suiteDeId;
  double _montantPrecedent = 0;

  final _dateFmt = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR');

  String _fmtQte(double q) {
    // Affichage FR avec virgule
    if (q % 1 == 0) return q.toStringAsFixed(0);
    final s = q
        .toStringAsFixed(3)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
    return s.replaceAll('.', ',');
  }

  double _parseQte(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    return double.tryParse(normalized) ?? 0;
  }

  @override
  void initState() {
    super.initState();
    _initialiser();
    _chargerNifstat();
  }

  Future<void> _initialiser() async {
    await _load();
    if (mounted) await _restaurerPanier();
  }

  Future<void> _chargerNifstat() async {
    final e = await EntrepriseService.charger();
    if (mounted) setState(() { _nif = e.nif; _stat = e.stat; });
  }

  Future<void> _modifierNifstat() async {
    final nifCtrl  = TextEditingController(text: _nif);
    final statCtrl = TextEditingController(text: _stat);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('NIF / STAT de l\'entreprise'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nifCtrl,
              decoration: const InputDecoration(labelText: 'NIF'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: statCtrl,
              decoration: const InputDecoration(labelText: 'STAT'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await EntrepriseService.sauvegarder(nif: nifCtrl.text, stat: statCtrl.text);
      if (mounted) {
        setState(() { _nif = nifCtrl.text.trim(); _stat = statCtrl.text.trim(); });
        showArgonSnackbar(context, 'NIF / STAT enregistrés', isSuccess: true);
      }
    }
    nifCtrl.dispose();
    statCtrl.dispose();
  }

  @override
  void dispose() {
    _qteCtrl.dispose();
    _searchCtrl.dispose();
    _clientCtrl.dispose();
    _commandeParCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final arts = await _db.getArticles();
    final clis = await _db.getClients();
    final vents = await _db.getVentes();
    if (mounted) {
      setState(() {
        _articles = arts.map(Article.fromMap).toList();
        _filtered = _articles;
        _clients = clis.map(Client.fromMap).toList();
        _filteredClients = _clients;
        _numFacture = vents.length + 1;
        _loading = false;
      });
    }
  }

  Future<void> _restaurerPanier() async {
    final sauvegarde = await PanierService.charger();
    if (sauvegarde == null || !mounted) return;
    
    // Vérifier que c'est pas trop vieux (plus de 24h)
    final ts = DateTime.parse(sauvegarde['timestamp'] as String);
    if (DateTime.now().difference(ts).inHours > 24) {
      await PanierService.effacer();
      return;
    }
    
    final ok = await showArgonConfirm(
      context,
      title: 'Panier non complété détecté',
      message: 'Continuer la facture #${sauvegarde['numFacture']} '
          'de ${ts.hour}:${ts.minute.toString().padLeft(2, '0')} ?',
      confirmLabel: 'Continuer',
      confirmColor: ArgonColors.info,
    );
    
    if (ok != true || !mounted) return;
    
    setState(() {
      _numFacture = sauvegarde['numFacture'] as int;
      _panier.clear();
      final lignes = sauvegarde['lignes'] as List;
      for (final l in lignes) {
        final m = l as Map<String, dynamic>;
        _panier.add(_PanierLigne(
          articleId: m['article_id'] as int,
          articleNom: m['article_nom'] as String,
          quantite: (m['quantite'] as num).toDouble(),
          prixUnitaire: (m['prix_unitaire'] as num).toDouble(),
          unite: m['unite'] as String,
          facteur: (m['facteur'] as num?)?.toDouble() ?? 1.0,
          controle: m['controle'] as bool? ?? false,
        ));
      }
      _client = _clients.cast<Client?>().firstWhere(
        (c) => c?.id == sauvegarde['clientId'],
        orElse: () => null,
      );
      if (_client != null) _clientCtrl.text = _client!.nom;
      _remise = (sauvegarde['remise'] as num).toDouble();
      _modePaiement = sauvegarde['modePaiement'] as String;
      _avecNifstat = sauvegarde['avecNifstat'] as bool? ?? false;
      _suiteDeId = sauvegarde['suiteDeId'] as int?;
      _montantPrecedent =
          (sauvegarde['montantPrecedent'] as num?)?.toDouble() ?? 0;
      _commandeParCtrl.text = sauvegarde['commandePar'] as String? ?? '';
    });
  }

  Future<void> _continuerFacture() async {
    try {
      final ventes = (await _db.getVentes()).map(Vente.fromMap).toList();
      if (!mounted) return;
      if (ventes.isEmpty) {
        showArgonSnackbar(context, 'Aucune facture disponible', isError: true);
        return;
      }
      final facturesContinuees = ventes
          .where((v) => v.suiteDeId != null)
          .map((v) => v.suiteDeId)
          .toSet();
      final parId = {for (final vente in ventes) vente.id: vente};
      int? origine(Vente vente) {
        final visites = <int>{};
        while (vente.suiteDeId != null && visites.add(vente.id!)) {
          final precedente = parId[vente.suiteDeId];
          if (precedente == null) return vente.suiteDeId;
          vente = precedente;
        }
        return vente.id;
      }
      String recherche = '';
      final selection = await showDialog<Vente>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, actualiser) {
            final filtre = ventes.where((v) =>
                v.id.toString().contains(recherche) ||
                (v.suiteDeId?.toString().contains(recherche) ?? false) ||
                (origine(v)?.toString().contains(recherche) ?? false) ||
                (v.clientNom ?? '').toLowerCase().contains(recherche.toLowerCase()))
                .toList();
            return AlertDialog(
              title: const Text('Continuer une facture'),
              content: SizedBox(
                width: double.maxFinite,
                height: 400,
                child: Column(children: [
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Numéro ou client',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) => actualiser(() => recherche = value.trim()),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filtre.isEmpty
                        ? const Center(child: Text('Aucune facture trouvée'))
                        : ListView.builder(
                            itemCount: filtre.length,
                            itemBuilder: (_, i) {
                              final vente = filtre[i];
                              final continuee = facturesContinuees.contains(vente.id);
                              return ListTile(
                                enabled: !continuee,
                                title: Text('Facture #${vente.id}'),
                                subtitle: Text(
                                  '${vente.clientNom ?? 'Client de passage'} · '
                                  '${formatAriaryComplet(vente.totalCumule)}'
                                  '${vente.suiteDeId == null ? '' : '\nSuite de #${vente.suiteDeId}'}'
                                  '${vente.suiteDeId == null ? '' : ' · Origine #${origine(vente)}'}'
                                  '${continuee ? '\nDéjà continuée : choisir sa dernière suite' : ''}',
                                ),
                                onTap: continuee ? null : () => Navigator.pop(ctx, vente),
                              );
                            },
                          ),
                  ),
                ]),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
              ],
            );
          },
        ),
      );
      if (selection == null || !mounted) return;
      Client? client;
      if (selection.clientId != null) {
        for (final c in _clients) {
          if (c.id == selection.clientId) {
            client = c;
            break;
          }
        }
        if (client == null) {
          showArgonSnackbar(context, 'Client de la facture introuvable', isError: true);
          return;
        }
      }
      final ok = await showArgonConfirm(
        context,
        title: 'Suite de la facture #${selection.id} ?',
        message: 'Montant précédent : ${formatAriaryComplet(selection.totalCumule)}.\n'
            'Les articles du panier seront les nouveaux articles de la suite. '
            'La facture précédente restera inchangée.',
        confirmLabel: 'Continuer',
      );
      if (ok != true || !mounted) return;
      setState(() {
        _suiteDeId = selection.id;
        _montantPrecedent = selection.totalCumule;
        _client = client;
        _clientCtrl.text = client?.nom ?? '';
        _showClientSearch = false;
        _avecNifstat = selection.avecNifstat;
      });
    } catch (e) {
      if (mounted) showArgonSnackbar(context, 'Erreur : $e', isError: true);
    }
  }

  void _filterArticles(String q) => setState(() {
    _filtered = q.isEmpty
        ? _articles
        : _articles
        .where((a) =>
    a.nom.toLowerCase().contains(q.toLowerCase()) ||
        (a.reference?.toLowerCase().contains(q.toLowerCase()) ??
            false))
        .toList();
  });

  void _filterClients(String q) => setState(() {
    _filteredClients = q.isEmpty
        ? _clients
        : _clients
        .where((c) =>
    c.nom.toLowerCase().contains(q.toLowerCase()) ||
        (c.telephone?.contains(q) ?? false))
        .toList();
  });

  void _openAdd() => setState(() {
    _indexEnEdition = null;
    _selectedArticle = null;
    _qteCtrl.text = '1';
    _showSearch = true;
    _searchCtrl.clear();
    _filtered = _articles;
  });

  void _openEdit(int index) {
    final ligne = _panier[index];
    final art = _articles.firstWhere(
          (a) => a.id == ligne.articleId,
      orElse: () => _articles.first,
    );
    setState(() {
      _indexEnEdition = index;
      _selectedArticle = art;
      _qteCtrl.text = _fmtQte(ligne.quantite);
      _showSearch = false;
    });
  }

  void _closePanneau() => setState(() {
    _indexEnEdition = null;
    _selectedArticle = null;
    _showSearch = false;
  });

  void _selectArticle(Article a) {
    setState(() {
      _selectedArticle = a;
      _qteCtrl.text = '1';
      _showSearch = false;
    });
  }

  void _selectClient(Client c) => setState(() {
    _client = c;
    _clientCtrl.text = c.nom;
    _showClientSearch = false;
  });

  void _ajouterOuModifier() {
    if (_selectedArticle == null) return;
    final qte = _parseQte(_qteCtrl.text);
    if (qte <= 0) {
      showArgonSnackbar(context, 'Quantité invalide', isError: true);
      return;
    }

    setState(() {
      if (_indexEnEdition != null) {
        _panier[_indexEnEdition!] = _PanierLigne(
          articleId: _selectedArticle!.id!,
          articleNom: _selectedArticle!.nom,
          unite: _selectedArticle!.uniteNom ?? 'u',
          quantite: qte,
          prixUnitaire: _selectedArticle!.prixVente,
        );
      } else {
        final idx =
        _panier.indexWhere((l) => l.articleId == _selectedArticle!.id);
        if (idx >= 0) {
          _panier[idx] = _PanierLigne(
            articleId: _selectedArticle!.id!,
            articleNom: _selectedArticle!.nom,
            unite: _selectedArticle!.uniteNom ?? _panier[idx].unite,
            quantite: _panier[idx].quantite + qte,
            prixUnitaire: _selectedArticle!.prixVente,
          );
        } else {
          _panier.add(
            _PanierLigne(
              articleId: _selectedArticle!.id!,
              articleNom: _selectedArticle!.nom,
              unite: _selectedArticle!.uniteNom ?? 'u',
              quantite: qte,
              prixUnitaire: _selectedArticle!.prixVente,
            ),
          );
        }
      }
      _closePanneau();
    });
  }

  void _supprimerLigne(int index) => setState(() {
    _panier.removeAt(index);
    if (_indexEnEdition == index) _closePanneau();
  });

  double get _sousTotal => _panier.fold(0, (s, l) => s + l.sousTotal);
  double get _total => _sousTotal - _remise;

  Future<void> _valider() async {
    if (_panier.isEmpty) {
      showArgonSnackbar(context, 'Le panier est vide', isError: true);
      return;
    }
    if (_modePaiement == 'credit' && _client == null) {
      showArgonSnackbar(
        context,
        'Sélectionnez un client pour la vente à crédit',
        isError: true,
      );
      return;
    }
    if (_suiteDeId != null && _total < 0) {
      showArgonSnackbar(context, 'La remise dépasse le montant des nouveaux articles',
          isError: true);
      return;
    }
    final ok = await showArgonConfirm(
      context,
      title: 'Valider la vente ?',
      message: '${_suiteDeId == null ? 'Total' : 'Nouvelle vente'} : ${formatAriaryComplet(_total)}\n'
          '${_suiteDeId == null ? '' : 'Total cumulé informatif : ${formatAriaryComplet(_montantPrecedent + _total)}\nLe paiement choisi concerne uniquement la nouvelle vente.\n'}'
          'La vente sera enregistrée puis la page d\'impression s\'ouvrira.',
      confirmLabel: 'Valider',
      confirmColor: ArgonColors.success,
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      final commandeParCopy = _commandeParCtrl.text.trim();
      final vente = {
        'client_id': _client?.id,
        'total': _total,
        'remise': _remise,
        'montant_paye': _modePaiement == 'credit' ? 0 : _total,
        'mode_paiement': _modePaiement,
        'statut': _modePaiement == 'credit' ? 'credit' : 'payee',
        'avec_nifstat': _avecNifstat ? 1 : 0,
        'commande_par': commandeParCopy,
        if (_suiteDeId != null) 'suite_de_id': _suiteDeId,
        if (_suiteDeId != null) 'montant_precedent': _montantPrecedent,
      };
      final lignes = _panier
          .map((l) => {
        'article_id': l.articleId,
        'quantite': l.quantite,
        'prix_unitaire': l.prixUnitaire,
        'remise': 0.0,
        'facteur': l.facteur,
        'controle': l.controle ? 1 : 0,
      })
          .toList();

      final venteId = await _db.insertVente(vente, lignes);

      final panierCopy = List<_PanierLigne>.from(_panier);
      final clientCopy = _client;
      final totalCopy = _total;
      final remiseCopy = _remise;
      final modeCopy = _modePaiement;
      final nifstatCopy = _avecNifstat;
      final suiteDeIdCopy = _suiteDeId;
      final montantPrecedentCopy = _montantPrecedent;

      String? erreurPanier;
      try {
        await PanierService.effacer();
      } catch (e) {
        erreurPanier = e.toString();
      }

      if (mounted) {
        setState(() {
          _panier.clear();
          _remise = 0;
          _client = null;
          _clientCtrl.clear();
          _commandeParCtrl.clear();
          _saving = false;
          _numFacture++;
          _avecNifstat = false;
          _suiteDeId = null;
          _montantPrecedent = 0;
          _closePanneau();
        });
        if (erreurPanier == null) {
          showArgonSnackbar(context, '✅ Vente validée !', isSuccess: true);
        } else {
          showArgonSnackbar(
            context,
            'Vente enregistrée, mais impossible d’effacer le panier sauvegardé : $erreurPanier',
            isError: true,
          );
        }
        _load();
        if (mounted) {
          showModalBottomSheet(
            context: context,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            builder: (_) => _ImpressionSheet(
              venteId: venteId,
              lignes: panierCopy,
              client: clientCopy,
              total: totalCopy,
              remise: remiseCopy,
              mode: modeCopy,
              dateFmt: _dateFmt,
              nif: nifstatCopy ? _nif : null,
              stat: nifstatCopy ? _stat : null,
              suiteDeId: suiteDeIdCopy,
              montantPrecedent: montantPrecedentCopy,
              commandePar: commandeParCopy,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showArgonSnackbar(context, 'Erreur: $e', isError: true);
      }
    }
  }

  Future<void> _ouvrirImpression() async {
    if (_panier.isEmpty) {
      showArgonSnackbar(context, 'Panier vide', isError: true);
      return;
    }
    final ok = await showArgonConfirm(
      context,
      title: 'Ouvrir l\'impression ?',
      message: 'Afficher la page d\'impression de cette vente ?',
      confirmLabel: 'Imprimer',
      confirmColor: ArgonColors.primary,
    );
    if (ok != true || !mounted) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _ImpressionSheet(
        venteId: _numFacture,
        lignes: _panier,
        client: _client,
        total: _total,
        remise: _remise,
        mode: _modePaiement,
        dateFmt: _dateFmt,
        nif: _avecNifstat ? _nif : null,
        stat: _avecNifstat ? _stat : null,
        suiteDeId: _suiteDeId,
        montantPrecedent: _montantPrecedent,
        commandePar: _commandeParCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final panneauOuvert = _selectedArticle != null || _showSearch;
    return WillPopScope(
      onWillPop: () async {
        if (_panier.isNotEmpty) {
          await PanierService.sauvegarder(
            numFacture: _numFacture,
            lignes: _panier.map((l) => {
              'article_id': l.articleId,
              'article_nom': l.articleNom,
              'quantite': l.quantite,
              'prix_unitaire': l.prixUnitaire,
              'unite': l.unite,
              'facteur': l.facteur,
              'controle': l.controle,
            }).toList(),
            clientId: _client?.id,
            clientNom: _client?.nom ?? '',
            remise: _remise,
            modePaiement: _modePaiement,
            avecNifstat: _avecNifstat,
            suiteDeId: _suiteDeId,
            montantPrecedent: _montantPrecedent,
            commandePar: _commandeParCtrl.text,
          );
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: ArgonColors.background,
        drawer: const ArgonDrawer(currentIndex: 4),
        bottomNavigationBar: const ArgonBottomNav(currentIndex: 2),
        appBar: _buildAppBar(),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: ArgonColors.primary),
              )
            : Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: panneauOuvert ? 6 : 10,
                          child: _buildTableau(),
                        ),
                        if (panneauOuvert)
                          Expanded(
                            flex: 4,
                            child: _showSearch
                                ? _buildPanneauRecherche()
                                : _buildPanneauForm(),
                          ),
                      ],
                    ),
                  ),
                  _buildFooter(),
                ],
              ),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Text('Vente #${_numFacture.toString().padLeft(4, '0')}'),
      actions: [
        IconButton(
          icon: const Icon(Icons.history_rounded, color: Colors.white),
          tooltip: 'Continuer une facture',
          onPressed: _loading || _saving ? null : _continuerFacture,
        ),
        if (_panier.isNotEmpty) ...[
          IconButton(
            icon: const Icon(Icons.print_rounded, color: Colors.white),
            tooltip: 'Imprimer',
            onPressed: _ouvrirImpression,
          ),
          TextButton.icon(
            onPressed: () async {
              final ok = await showArgonConfirm(
                context,
                title: 'Vider le panier',
                message: 'Supprimer tous les articles ?',
              );
              if (ok == true) {
                setState(() {
                  _panier.clear();
                  _closePanneau();
                });
              }
            },
            icon: const Icon(
              Icons.delete_sweep_rounded,
              color: Colors.white70,
              size: 18,
            ),
            label: const Text(
              'Vider',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: MediaQuery.of(context).size.width * 0.38,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _clientCtrl,
                  enabled: _suiteDeId == null,
                  onChanged: (v) {
                    _filterClients(v);
                    setState(() => _showClientSearch = v.isNotEmpty);
                    if (v.isEmpty) setState(() => _client = null);
                  },
                  onTap: () => setState(() {
                    _showClientSearch = true;
                    _filteredClients = _clients;
                  }),
                  decoration: const InputDecoration(
                    labelText: 'Client',
                    hintText: 'Rechercher...',
                    prefixIcon: Icon(
                      Icons.person_search_rounded,
                      color: ArgonColors.secondary,
                      size: 18,
                    ),
                    isDense: true,
                    contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  ),
                ),
                if (_showClientSearch && _filteredClients.isNotEmpty)
                  Material(
                    elevation: 4,
                    borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(8)),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 150),
                      child: ListView(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        children: [
                          ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.person_outline_rounded,
                              color: ArgonColors.secondary,
                              size: 16,
                            ),
                            title: const Text(
                              'Client de passage',
                              style: TextStyle(
                                fontSize: 12,
                                color: ArgonColors.secondary,
                              ),
                            ),
                            onTap: () => setState(() {
                              _client = null;
                              _clientCtrl.clear();
                              _showClientSearch = false;
                            }),
                          ),
                          const Divider(height: 1),
                          ..._filteredClients.map(
                                (c) => ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                radius: 12,
                                backgroundColor:
                                ArgonColors.primary.withValues(alpha: 0.1),
                                child: Text(
                                  c.initiales,
                                  style: const TextStyle(
                                    color: ArgonColors.primary,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              title: Text(
                                c.nom,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: c.telephone != null
                                  ? Text(
                                c.telephone!,
                                style: const TextStyle(fontSize: 10),
                              )
                                  : null,
                              trailing: c.aCredit
                                  ? Text(
                                '${c.credit.toStringAsFixed(0)} Ar',
                                style: const TextStyle(
                                  color: ArgonColors.danger,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                                  : null,
                              onTap: () => _selectClient(c),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                _modeBtn('especes', '💵 Espèces'),
                const SizedBox(width: 4),
                _modeBtn('credit', '💳 Crédit'),
                const SizedBox(width: 4),
                _modeBtn('mobile', '📱 Mobile'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeBtn(String mode, String label) {
    final selected = _modePaiement == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _modePaiement = mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? ArgonColors.primary : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected ? ArgonColors.primary : Colors.grey.shade300,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : ArgonColors.secondary,
              fontSize: 10,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTableau() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              const SizedBox(width: 32),
              const Expanded(
                flex: 3,
                child: Text(
                  'Référence',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: ArgonColors.dark,
                  ),
                ),
              ),
              const Expanded(
                flex: 2,
                child: Text(
                  'Quantité',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: ArgonColors.dark,
                  ),
                ),
              ),
              const Expanded(
                flex: 2,
                child: Text(
                  'Prix Unit.',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: ArgonColors.dark,
                  ),
                ),
              ),
              const Expanded(
                flex: 2,
                child: Text(
                  'Total',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: ArgonColors.dark,
                  ),
                ),
              ),
              GestureDetector(
                onTap: _openAdd,
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    border: Border.all(color: ArgonColors.primary),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'ADD',
                    style: TextStyle(
                      color: ArgonColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _panier.isEmpty
              ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_cart_outlined,
                  size: 52,
                  color: ArgonColors.light,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Panier vide — Appuyez sur ADD',
                  style: TextStyle(
                    color: ArgonColors.secondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          )
              : ListView.separated(
            padding: EdgeInsets.zero,
            itemCount: _panier.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) => _buildLigne(i),
          ),
        ),
      ],
    );
  }

  Widget _buildLigne(int i) {
    final l = _panier[i];
    final isSelected = _indexEnEdition == i;
    return Container(
      color:
      isSelected ? ArgonColors.primary.withValues(alpha: 0.05) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Checkbox(
              value: l.controle,
              activeColor: ArgonColors.primary,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              semanticLabel: 'Article ${l.articleNom} contrôlé',
              onChanged: _saving ? null : (value) => setState(() {
                _panier[i] = l.avecControle(value ?? false);
              }),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              l.articleNom,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? ArgonColors.primary : ArgonColors.dark,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${_fmtQte(l.quantite)} ${l.unite}',
              style: const TextStyle(fontSize: 12, color: ArgonColors.dark),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${l.prixUnitaire.toStringAsFixed(0)} F',
              style: const TextStyle(fontSize: 12, color: ArgonColors.dark),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${l.sousTotal.toStringAsFixed(0)} F',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: ArgonColors.primary,
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _actionBtn(
                label: 'Edit',
                color: ArgonColors.primary,
                onTap: () => _openEdit(i),
              ),
              const SizedBox(width: 4),
              _actionBtn(
                label: 'Remove',
                color: ArgonColors.danger,
                onTap: () => _supprimerLigne(i),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionBtn({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildPanneauRecherche() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          left: BorderSide(color: ArgonColors.background, width: 2),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            color: ArgonColors.primary,
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Sélectionner un Article',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _closePanneau,
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              controller: _searchCtrl,
              autofocus: true,
              onChanged: _filterArticles,
              decoration: const InputDecoration(
                hintText: 'Rechercher...',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: ArgonColors.secondary,
                  size: 18,
                ),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: _filtered.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final a = _filtered[i];
                return InkWell(
                  onTap: () => _selectArticle(a),
                  child: Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.nom,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: ArgonColors.dark,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${a.prixVente.toStringAsFixed(0)} Ar'
                                    '${a.uniteNom != null ? ' / ${a.uniteNom}' : ''}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: ArgonColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (a.categorieNom != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color:
                              ArgonColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              a.categorieNom!,
                              style: const TextStyle(
                                color: ArgonColors.primary,
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanneauForm() {
    final isEdit = _indexEnEdition != null;
    final couleur = isEdit ? const Color(0xFF00ACC1) : ArgonColors.primary;
    final prixAuto = _selectedArticle?.prixVente ?? 0;
    final qte = _parseQte(_qteCtrl.text);
    final sousTotal = qte * prixAuto;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          left: BorderSide(color: ArgonColors.background, width: 2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            color: couleur,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    isEdit ? 'Modifier Produit' : 'Ajouter Produit',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _closePanneau,
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _formLabel('Référence:', required: true),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => setState(() {
                      _showSearch = true;
                      _searchCtrl.clear();
                      _filtered = _articles;
                    }),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: ArgonColors.light.withValues(alpha: 0.5),
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _selectedArticle?.nom ?? 'Sélectionner...',
                              style: TextStyle(
                                color: _selectedArticle != null
                                    ? ArgonColors.dark
                                    : ArgonColors.secondary,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(
                            Icons.arrow_drop_down_rounded,
                            color: ArgonColors.secondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_selectedArticle != null) ...[
                    const SizedBox(height: 14),
                    _formLabel('Prix Unitaire:'),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: ArgonColors.primary.withValues(alpha: 0.05),
                        border: Border.all(
                          color: ArgonColors.primary.withValues(alpha: 0.3),
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_rounded,
                            color: ArgonColors.primary,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${prixAuto.toStringAsFixed(0)} Ar',
                              style: const TextStyle(
                                color: ArgonColors.primary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '(${_selectedArticle!.uniteNom ?? 'u'})',
                            style: const TextStyle(
                              color: ArgonColors.secondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _formLabel('Quantité:', required: true),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _qteCtrl,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9\.,]')),
                    ],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: '1',
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Align(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            _selectedArticle?.uniteNom ?? 'u',
                            style: const TextStyle(
                              color: ArgonColors.secondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: ArgonColors.light.withValues(alpha: 0.5),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: ArgonColors.light.withValues(alpha: 0.5),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                        const BorderSide(color: ArgonColors.primary, width: 2),
                      ),
                    ),
                  ),
                  if (_selectedArticle != null && qte > 0) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isEdit
                              ? const [Color(0xFF00ACC1), Color(0xFF0097A7)]
                              : [ArgonColors.primary, const Color(0xFF825EE4)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Sous-total:',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                          Flexible(
                            child: Text(
                              '${sousTotal.toStringAsFixed(0)} Ar',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: couleur,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: _selectedArticle == null ? null : _ajouterOuModifier,
                      child: Text(
                        isEdit ? 'Modifier' : 'Ajouter au Panier',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formLabel(String label, {bool required = false}) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: ArgonColors.dark,
          ),
        ),
        if (required)
          const Text(
            ' *',
            style: TextStyle(
              color: ArgonColors.danger,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }

  Widget _buildFooter() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_suiteDeId != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Suite #$_suiteDeId · Précédent : ${formatAriaryComplet(_montantPrecedent)}'
                    ' · Cumul : ${formatAriaryComplet(_montantPrecedent + _total)}',
                    style: const TextStyle(fontSize: 11, color: ArgonColors.primary),
                  ),
                ),
                IconButton(
                  tooltip: 'Annuler la suite de facture',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => setState(() {
                    _suiteDeId = null;
                    _montantPrecedent = 0;
                  }),
                ),
              ],
            ),
          const Divider(height: 1),
          const SizedBox(height: 6),
          TextField(
            controller: _commandeParCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Commande effectuée par',
              hintText: 'Nom (facultatif)',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Text(
                'Remise:',
                style: TextStyle(fontSize: 12, color: ArgonColors.secondary),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 70,
                child: TextField(
                  keyboardType: TextInputType.number,
                  onChanged: (v) =>
                      setState(() => _remise = double.tryParse(v) ?? 0),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding:
                    EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    suffixText: 'F',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: () => setState(() => _avecNifstat = !_avecNifstat),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _avecNifstat,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      activeColor: ArgonColors.primary,
                      onChanged: (v) => setState(() => _avecNifstat = v ?? false),
                    ),
                    const Text(
                      'NIF/STAT',
                      style: TextStyle(fontSize: 12, color: ArgonColors.dark),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 16, color: ArgonColors.secondary),
                tooltip: 'Modifier NIF / STAT',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(4),
                onPressed: _modifierNifstat,
              ),
              const Spacer(),
              Text(
                '${_panier.length} article(s)',
                style: const TextStyle(
                  color: ArgonColors.secondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sous-total : ${_sousTotal.toStringAsFixed(0)} Ar',
                    style: const TextStyle(
                      color: ArgonColors.secondary,
                      fontSize: 11,
                    ),
                  ),
                  if (_remise > 0)
                    Text(
                      'Remise : - ${_remise.toStringAsFixed(0)} Ar',
                      style: const TextStyle(
                        color: ArgonColors.danger,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _suiteDeId == null ? 'TOTAL' : 'NOUVELLE VENTE',
                      style: const TextStyle(
                        color: ArgonColors.secondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${_total.toStringAsFixed(0)} Ar',
                      style: const TextStyle(
                        color: ArgonColors.primary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (_panier.isNotEmpty) ...[
                IconButton(
                  icon:
                  const Icon(Icons.print_outlined, color: ArgonColors.secondary),
                  tooltip: 'Aperçu impression',
                  onPressed: _ouvrirImpression,
                ),
                const SizedBox(width: 6),
              ],
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _saving || _panier.isEmpty ? null : _valider,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ArgonColors.success,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: _saving
                      ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  label: Text(
                    _saving ? 'Validation...' : 'Valider',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PanierLigne {
  final int articleId;
  final String articleNom;
  final String unite;
  final double quantite;
  final double prixUnitaire;
  final double facteur;
  final bool controle;

  const _PanierLigne({
    required this.articleId,
    required this.articleNom,
    required this.unite,
    required this.quantite,
    required this.prixUnitaire,
    this.facteur = 1.0,
    this.controle = false,
  });

  double get sousTotal => quantite * prixUnitaire;

  _PanierLigne avecControle(bool controle) => _PanierLigne(
    articleId: articleId,
    articleNom: articleNom,
    unite: unite,
    quantite: quantite,
    prixUnitaire: prixUnitaire,
    facteur: facteur,
    controle: controle,
  );
}

class _ImpressionSheet extends StatefulWidget {
  final int venteId;
  final List<_PanierLigne> lignes;
  final Client? client;
  final double total;
  final double remise;
  final String mode;
  final DateFormat dateFmt;
  final String? nif;
  final String? stat;
  final int? suiteDeId;
  final double montantPrecedent;
  final String commandePar;

  const _ImpressionSheet({
    required this.venteId,
    required this.lignes,
    required this.client,
    required this.total,
    required this.remise,
    required this.mode,
    required this.dateFmt,
    this.nif,
    this.stat,
    this.suiteDeId,
    this.montantPrecedent = 0,
    this.commandePar = '',
  });

  @override
  State<_ImpressionSheet> createState() => _ImpressionSheetState();
}

class _ImpressionSheetState extends State<_ImpressionSheet> {
  String _format = 'A4';

  String _fmtQte(double q) {
    if (q % 1 == 0) return q.toStringAsFixed(0);
    final s = q
        .toStringAsFixed(3)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
    return s.replaceAll('.', ',');
  }

  static const List<Map<String, dynamic>> _formats = [
    {
      'label': 'A4',
      'desc': '210×297 mm',
      'icon': Icons.picture_as_pdf_rounded
    },
    {'label': 'A5', 'desc': '148×210 mm', 'icon': Icons.article_rounded},
    {'label': 'A6', 'desc': '105×148 mm', 'icon': Icons.note_rounded},
    {'label': '80mm', 'desc': 'Ticket 80mm', 'icon': Icons.receipt_rounded},
    {
      'label': '70mm',
      'desc': 'Ticket 70mm',
      'icon': Icons.receipt_long_rounded
    },
  ];

  PdfPageFormat _getFormat() {
    switch (_format) {
      case 'A5':
        return PdfPageFormat.a5;
      case 'A6':
        return PdfPageFormat.a6;
      case '80mm':
        return PdfPageFormat(
          80 * PdfPageFormat.mm,
          double.infinity,
          marginAll: 4 * PdfPageFormat.mm,
        );
      case '70mm':
        return PdfPageFormat(
          70 * PdfPageFormat.mm,
          double.infinity,
          marginAll: 3 * PdfPageFormat.mm,
        );
      default:
        return PdfPageFormat.a4;
    }
  }

  bool get _isTicket => _format == '80mm' || _format == '70mm';

  Future<void> _imprimer() async {
    final pdf = pw.Document();
    final fmt = _getFormat();
    final now = DateTime.now();
    final sousTotal = widget.lignes.fold<double>(0, (s, l) => s + l.sousTotal);

    pdf.addPage(
      pw.Page(
        pageFormat: fmt,
        margin: _isTicket
            ? const pw.EdgeInsets.all(4)
            : const pw.EdgeInsets.all(24),
        build: (ctx) =>
        _isTicket ? _buildTicket(now, sousTotal) : _buildFacture(now, sousTotal),
      ),
    );

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'Facture_${widget.venteId.toString().padLeft(4, '0')}',
    );
  }

  pw.Widget _buildTicket(DateTime now, double sousTotal) {
    final bold = pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold);
    final normal = const pw.TextStyle(fontSize: 8);
    final small = pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold);
    final sep = pw.Divider(thickness: 0.5);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text('ANK GESTION', style: bold),
        pw.Text('Gestion Commerciale', style: normal),
        if (widget.nif != null) pw.Text('NIF : ${widget.nif}', style: normal),
        if (widget.stat != null) pw.Text('STAT : ${widget.stat}', style: normal),
        sep,
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Facture #${widget.venteId.toString().padLeft(4, '0')}',
              style: small,
            ),
            pw.Text(widget.dateFmt.format(now), style: normal),
          ],
        ),
        if (widget.client != null) pw.Text('Client: ${widget.client!.nom}', style: normal),
        if (widget.commandePar.isNotEmpty)
          pw.Text('Commande effectuée par : ${widget.commandePar}', style: normal),
        sep,
        pw.Row(
          children: [
            pw.Expanded(flex: 3, child: pw.Text('Article', style: small)),
            pw.Expanded(flex: 2, child: pw.Text('Qté', style: small)),
            pw.Expanded(flex: 2, child: pw.Text('P.U', style: small)),
            pw.Expanded(flex: 2, child: pw.Text('Total', style: small)),
          ],
        ),
        sep,
        ...widget.lignes.map(
              (l) => pw.Row(
            children: [
              pw.Expanded(flex: 3, child: articleAvecCasePdf(
                l.articleNom, normal, taille: 7, controle: l.controle)),
              pw.Expanded(
                flex: 2,
                child: pw.Text('${_fmtQte(l.quantite)} ${l.unite}', style: normal),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(l.prixUnitaire.toStringAsFixed(0), style: normal),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(l.sousTotal.toStringAsFixed(0), style: normal),
              ),
            ],
          ),
        ),
        sep,
        if (widget.remise > 0)
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Remise:', style: normal),
              pw.Text('- ${widget.remise.toStringAsFixed(0)} Ar', style: normal),
            ],
          ),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(widget.suiteDeId == null ? 'TOTAL:' : 'Nouvelle vente:', style: bold),
            pw.Text('${widget.total.toStringAsFixed(0)} Ar', style: bold),
          ],
        ),
        ...buildSuiteFacturePdf(
          suiteDeId: widget.suiteDeId,
          montantPrecedent: widget.montantPrecedent,
          montantNouveau: widget.total,
          style: normal,
        ),
        sep,
        pw.Text('Mode: ${widget.mode}', style: normal),
        pw.SizedBox(height: 8),
        pw.Text('Merci pour votre achat !', style: normal),
        pw.Text('--- ANK GESTION ---', style: normal),
      ],
    );
  }

  pw.Widget _buildFacture(DateTime now, double sousTotal) {
    final primary = PdfColor.fromHex('#5E72E4');
    final grey = PdfColor.fromHex('#8898AA');
    final danger = PdfColor.fromHex('#F5365C');
    final h1 = pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold);
    final h2 = pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold);
    final h3 = pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold);
    final body = const pw.TextStyle(fontSize: 10);
    final sub = const pw.TextStyle(fontSize: 9);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('ANK GESTION', style: h1.copyWith(color: primary)),
                pw.Text(
                  'Application de Gestion Commerciale',
                  style: body.copyWith(color: grey),
                ),
                if (widget.nif != null) pw.Text('NIF : ${widget.nif}', style: sub),
                if (widget.stat != null) pw.Text('STAT : ${widget.stat}', style: sub),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('FACTURE', style: h2),
                pw.Text(
                  '#${widget.venteId.toString().padLeft(4, '0')}',
                  style: h2.copyWith(color: primary),
                ),
                pw.Text(widget.dateFmt.format(now), style: sub.copyWith(color: grey)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Divider(color: primary, thickness: 1.5),
        pw.SizedBox(height: 12),
        if (widget.client != null) ...[
          pw.Text('FACTURER À:', style: h3.copyWith(color: grey)),
          pw.SizedBox(height: 4),
          pw.Text(
            widget.client!.nom,
            style: body.copyWith(fontWeight: pw.FontWeight.bold),
          ),
          if (widget.client!.telephone != null)
            pw.Text('Tél: ${widget.client!.telephone}', style: sub),
          if (widget.client!.adresse != null)
            pw.Text('Adresse: ${widget.client!.adresse}', style: sub),
          pw.SizedBox(height: 12),
        ],
        if (widget.commandePar.isNotEmpty) ...[
          pw.Text('Commande effectuée par : ${widget.commandePar}', style: body),
          pw.SizedBox(height: 8),
        ],
        pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: grey, width: 0.5),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
          ),
          child: pw.Column(
            children: [
              pw.Container(
                color: primary,
                padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 4,
                      child: pw.Text(
                        'Article',
                        style: h3.copyWith(color: PdfColors.white),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        'Qté',
                        style: h3.copyWith(color: PdfColors.white),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        'Prix Unit.',
                        style: h3.copyWith(color: PdfColors.white),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        'Total',
                        style: h3.copyWith(color: PdfColors.white),
                      ),
                    ),
                  ],
                ),
              ),
              ...widget.lignes.asMap().entries.map((e) {
                final l = e.value;
                return pw.Container(
                  color: e.key.isEven ? PdfColors.grey100 : PdfColors.white,
                  padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  child: pw.Row(
                    children: [
                      pw.Expanded(flex: 4, child: articleAvecCasePdf(
                        l.articleNom, body, controle: l.controle)),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text('${_fmtQte(l.quantite)} ${l.unite}', style: body),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text('${l.prixUnitaire.toStringAsFixed(0)} Ar', style: body),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text('${l.sousTotal.toStringAsFixed(0)} Ar', style: body),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.SizedBox(
            width: 200,
            child: pw.Column(
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Sous-total:', style: body),
                    pw.Text('${sousTotal.toStringAsFixed(0)} Ar', style: body),
                  ],
                ),
                if (widget.remise > 0) ...[
                  pw.SizedBox(height: 2),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Remise:', style: body.copyWith(color: danger)),
                      pw.Text(
                        '- ${widget.remise.toStringAsFixed(0)} Ar',
                        style: body.copyWith(color: danger),
                      ),
                    ],
                  ),
                ],
                pw.Divider(thickness: 0.5),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(widget.suiteDeId == null ? 'TOTAL:' : 'Nouvelle vente:', style: h3),
                    pw.Text(
                      '${widget.total.toStringAsFixed(0)} Ar',
                      style: h3.copyWith(color: primary),
                    ),
                  ],
                ),
                ...buildSuiteFacturePdf(
                  suiteDeId: widget.suiteDeId,
                  montantPrecedent: widget.montantPrecedent,
                  montantNouveau: widget.total,
                  style: sub,
                ),
              ],
            ),
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
          ),
          child: pw.Row(
            children: [
              pw.Text('Mode de paiement: ', style: body.copyWith(color: grey)),
              pw.Text(widget.mode, style: body.copyWith(fontWeight: pw.FontWeight.bold)),
            ],
          ),
        ),
        pw.Spacer(),
        pw.Divider(color: grey, thickness: 0.5),
        pw.Center(
          child: pw.Text(
            'Merci pour votre confiance — ANK GESTION',
            style: sub.copyWith(color: grey),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.print_rounded, color: ArgonColors.primary),
              const SizedBox(width: 10),
              Text(
                'Imprimer #${widget.venteId.toString().padLeft(4, '0')}',
                style: ArgonTextStyles.heading2,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Format d\'impression :', style: ArgonTextStyles.body),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.8,
            ),
            itemCount: _formats.length,
            itemBuilder: (_, i) {
              final f = _formats[i];
              final selected = _format == f['label'];
              return GestureDetector(
                onTap: () => setState(() => _format = f['label'] as String),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected
                        ? ArgonColors.primary.withValues(alpha: 0.1)
                        : Colors.grey.shade50,
                    border: Border.all(
                      color: selected ? ArgonColors.primary : Colors.grey.shade300,
                      width: selected ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        f['icon'] as IconData,
                        color: selected ? ArgonColors.primary : ArgonColors.secondary,
                        size: 20,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        f['label'] as String,
                        style: TextStyle(
                          color: selected ? ArgonColors.primary : ArgonColors.dark,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        f['desc'] as String,
                        style: const TextStyle(color: ArgonColors.secondary, fontSize: 9),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: ArgonColors.primary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: ArgonColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: ArgonColors.primary,
                  size: 14,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isTicket
                        ? 'Ticket thermique $_format — impression compacte'
                        : 'Format $_format — facture complète avec en-tête',
                    style: const TextStyle(color: ArgonColors.primary, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: ArgonColors.secondary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Annuler', style: TextStyle(color: ArgonColors.secondary)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    await _imprimer();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ArgonColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.print_rounded, color: Colors.white, size: 18),
                  label: Text(
                    'Imprimer en $_format',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}