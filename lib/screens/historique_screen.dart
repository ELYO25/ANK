import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/theme.dart';
import '../core/database.dart';
import '../models/vente.dart';
import '../widgets/argon_card.dart';
import '../widgets/argon_drawer.dart';
import '../widgets/argon_bottom_nav.dart';
import '../widgets/facture_suite_pdf.dart';
import '../widgets/facture_article_pdf.dart';
import '../services/entreprise_service.dart';
import '../services/recherche_service.dart';

class HistoriqueScreen extends StatefulWidget {
  const HistoriqueScreen({super.key});
  @override
  State<HistoriqueScreen> createState() => _HistoriqueScreenState();
}

class _HistoriqueScreenState extends State<HistoriqueScreen> {
  final _db      = DatabaseHelper.instance;
  final _rechercheCtrl = TextEditingController();
  List<Vente>    _ventes  = [];
  String _recherche = '';
  bool           _loading = true;
  DateTime?      _dateDebut;
  DateTime?      _dateFin;

  final _dateFmt = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR');
  final _dFmt    = DateFormat('dd/MM/yyyy', 'fr_FR');
  String _nif  = '';
  String _stat = '';

  List<Vente> get _ventesFiltrees {
    return _ventes.where((vente) => RechercheService.correspond(
      [vente.clientNom, vente.id?.toString()],
      _recherche,
    )).toList();
  }

  @override
  void initState() {
    super.initState();
    _load();
    EntrepriseService.charger().then((e) {
      if (mounted) setState(() { _nif = e.nif; _stat = e.stat; });
    });
  }

  @override
  void dispose() {
    _rechercheCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await _db.getVentes(
      dateDebut: _dateDebut?.toIso8601String(),
      dateFin:   _dateFin?.toIso8601String(),
    );
    if (mounted) {
      setState(() {
        _ventes  = rows.map(Vente.fromMap).toList();
        _loading = false;
      });
    }
  }

  Future<void> _pickDate(bool isDebut) async {
    final d = await showDatePicker(
      context:     context,
      initialDate: DateTime.now(),
      firstDate:   DateTime(2020),
      lastDate:    DateTime.now(),
    );
    if (d != null) {
      setState(() {
        if (isDebut) _dateDebut = d;
        else         _dateFin   = d;
      });
      _load();
    }
  }

  // ─── Impression d'une vente spécifique ───────────────────────
  Future<void> _imprimerVente(Vente v, List<LigneVente> lignes) async {
    // Choix du format
    String format = 'A4';
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _FormatChooser(
        venteId: v.id!,
        onChoisir: (f) { format = f; Navigator.pop(ctx); },
      ),
    );

    final pdf       = pw.Document();
    final now       = v.dateVente != null
        ? DateTime.tryParse(v.dateVente!) ?? DateTime.now()
        : DateTime.now();
    final isTicket  = format == '70mm' || format == '80mm';
    final pageFormat = _getFormat(format);
    final sousTotal  = lignes.fold<double>(0, (s, l) => s + l.sousTotal);

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin:     isTicket
            ? const pw.EdgeInsets.all(4)
            : const pw.EdgeInsets.all(24),
        build: (ctx) => isTicket
            ? _buildTicket(v, lignes, now, sousTotal)
            : _buildFacture(v, lignes, now, sousTotal),
      ),
    );

    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name:     'Facture_${v.id.toString().padLeft(4, '0')}',
    );
  }

  PdfPageFormat _getFormat(String f) {
    switch (f) {
      case 'A5':   return PdfPageFormat.a5;
      case 'A6':   return PdfPageFormat.a6;
      case '80mm': return PdfPageFormat(
          80 * PdfPageFormat.mm, double.infinity,
          marginAll: 4 * PdfPageFormat.mm);
      case '70mm': return PdfPageFormat(
          70 * PdfPageFormat.mm, double.infinity,
          marginAll: 3 * PdfPageFormat.mm);
      default:     return PdfPageFormat.a4;
    }
  }

  // ─── Ticket ──────────────────────────────────────────────────
  pw.Widget _buildTicket(
      Vente v, List<LigneVente> lignes, DateTime now, double sousTotal) {
    final bold   = pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold);
    final normal = const pw.TextStyle(fontSize: 8);
    final small  = pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold);
    final sep    = pw.Divider(thickness: 0.5);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text('ANK GESTION', style: bold),
        pw.Text('Gestion Commerciale', style: normal),
        if (v.avecNifstat) pw.Text('NIF : $_nif', style: normal),
        if (v.avecNifstat) pw.Text('STAT : $_stat', style: normal),
        sep,
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('Facture #${v.id.toString().padLeft(4, '0')}', style: small),
          pw.Text(_dateFmt.format(now), style: normal),
        ]),
        if (v.clientNom != null)
          pw.Text('Client: ${v.clientNom}', style: normal),
        if (v.commandePar?.isNotEmpty == true)
          pw.Text('Commande effectuée par : ${v.commandePar}', style: normal),
        sep,
        pw.Row(children: [
          pw.Expanded(flex: 3, child: pw.Text('Article', style: small)),
          pw.Expanded(flex: 2, child: pw.Text('Qté',     style: small)),
          pw.Expanded(flex: 2, child: pw.Text('P.U',     style: small)),
          pw.Expanded(flex: 2, child: pw.Text('Total',   style: small)),
        ]),
        sep,
        ...lignes.map((l) => pw.Row(children: [
          pw.Expanded(flex: 3,
              child: articleAvecCasePdf(
                  l.articleNom ?? '', normal, taille: 7, controle: l.controle)),
          pw.Expanded(flex: 2,
              child: pw.Text('${_fmtQte(l.quantite)} ${l.unite ?? ''}'.trim(), style: normal)),
          pw.Expanded(flex: 2,
              child: pw.Text(l.prixUnitaire.toStringAsFixed(0), style: normal)),
          pw.Expanded(flex: 2,
              child: pw.Text(l.sousTotal.toStringAsFixed(0), style: normal)),
        ])),
        sep,
        if (v.remise > 0)
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Remise:', style: normal),
                pw.Text('- ${v.remise.toStringAsFixed(0)} Ar', style: normal),
              ]),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(v.suiteDeId == null ? 'TOTAL:' : 'Nouvelle vente:', style: bold),
              // ✅ Ariary
              pw.Text('${v.total.toStringAsFixed(0)} Ar', style: bold),
            ]),
        ...buildSuiteFacturePdf(
          suiteDeId: v.suiteDeId,
          montantPrecedent: v.montantPrecedent,
          montantNouveau: v.total,
          style: normal,
        ),
        sep,
        pw.Text('Mode: ${v.modePaiement}', style: normal),
        pw.SizedBox(height: 8),
        pw.Text('Merci pour votre achat !', style: normal),
        pw.Text('--- ANK GESTION ---', style: normal),
      ],
    );
  }

  // ─── Facture A4/A5/A6 ────────────────────────────────────────
  pw.Widget _buildFacture(
      Vente v, List<LigneVente> lignes, DateTime now, double sousTotal) {
    final primary = PdfColor.fromHex('#5E72E4');
    final grey    = PdfColor.fromHex('#8898AA');
    final danger  = PdfColor.fromHex('#F5365C');
    final h1      = pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold);
    final h2      = pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold);
    final h3      = pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold);
    final body    = const pw.TextStyle(fontSize: 10);
    final sub     = const pw.TextStyle(fontSize: 9);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('ANK GESTION', style: h1.copyWith(color: primary)),
            pw.Text('Application de Gestion Commerciale',
                style: body.copyWith(color: grey)),
            if (v.avecNifstat) pw.Text('NIF : $_nif', style: sub),
            if (v.avecNifstat) pw.Text('STAT : $_stat', style: sub),
          ]),
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text('FACTURE', style: h2),
            pw.Text('#${v.id.toString().padLeft(4, '0')}',
                style: h2.copyWith(color: primary)),
            pw.Text(_dateFmt.format(now), style: sub.copyWith(color: grey)),
          ]),
        ]),
        pw.SizedBox(height: 16),
        pw.Divider(color: primary, thickness: 1.5),
        pw.SizedBox(height: 12),
        if (v.clientNom != null) ...[
          pw.Text('FACTURER À:', style: h3.copyWith(color: grey)),
          pw.SizedBox(height: 4),
          pw.Text(v.clientNom!,
              style: body.copyWith(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 12),
        ],
        if (v.commandePar?.isNotEmpty == true) ...[
          pw.Text('Commande effectuée par : ${v.commandePar}', style: body),
          pw.SizedBox(height: 8),
        ],
        pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: grey, width: 0.5),
            borderRadius:
            const pw.BorderRadius.all(pw.Radius.circular(4)),
          ),
          child: pw.Column(children: [
            pw.Container(
              color:   primary,
              padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8, vertical: 6),
              child: pw.Row(children: [
                pw.Expanded(flex: 4,
                    child: pw.Text('Article',
                        style: h3.copyWith(color: PdfColors.white))),
                pw.Expanded(flex: 2,
                    child: pw.Text('Quantité',
                        style: h3.copyWith(color: PdfColors.white))),
                pw.Expanded(flex: 2,
                    child: pw.Text('Prix Unit.',
                        style: h3.copyWith(color: PdfColors.white))),
                pw.Expanded(flex: 2,
                    child: pw.Text('Total',
                        style: h3.copyWith(color: PdfColors.white))),
              ]),
            ),
            ...lignes.asMap().entries.map((e) {
              final i = e.key;
              final l = e.value;
              return pw.Container(
                color: i.isEven ? PdfColors.grey100 : PdfColors.white,
                padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8, vertical: 5),
                child: pw.Row(children: [
                  pw.Expanded(flex: 4,
                      child: articleAvecCasePdf(
                          l.articleNom ?? '', body, controle: l.controle)),
                  pw.Expanded(flex: 2,
                      child: pw.Text(
                          '${_fmtQte(l.quantite)} ${l.unite ?? ''}'.trim(),
                          style: body)),
                  pw.Expanded(flex: 2,
                      // ✅ Ariary
                      child: pw.Text(
                          '${l.prixUnitaire.toStringAsFixed(0)} Ar',
                          style: body)),
                  pw.Expanded(flex: 2,
                      child: pw.Text(
                          '${l.sousTotal.toStringAsFixed(0)} Ar',
                          style: body)),
                ]),
              );
            }),
          ]),
        ),
        pw.SizedBox(height: 12),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.SizedBox(
            width: 200,
            child: pw.Column(children: [
              pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Sous-total:', style: body),
                    pw.Text('${sousTotal.toStringAsFixed(0)} Ar', style: body),
                  ]),
              if (v.remise > 0) ...[
                pw.SizedBox(height: 2),
                pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Remise:', style: body.copyWith(color: danger)),
                      pw.Text('- ${v.remise.toStringAsFixed(0)} Ar',
                          style: body.copyWith(color: danger)),
                    ]),
              ],
              pw.Divider(thickness: 0.5),
              pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(v.suiteDeId == null ? 'TOTAL:' : 'Nouvelle vente:', style: h3),
                    // ✅ Ariary
                    pw.Text('${v.total.toStringAsFixed(0)} Ar',
                        style: h3.copyWith(color: primary)),
                  ]),
              ...buildSuiteFacturePdf(
                suiteDeId: v.suiteDeId,
                montantPrecedent: v.montantPrecedent,
                montantNouveau: v.total,
                style: sub,
              ),
            ]),
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            borderRadius:
            const pw.BorderRadius.all(pw.Radius.circular(4)),
          ),
          child: pw.Row(children: [
            pw.Text('Mode de paiement: ', style: body.copyWith(color: grey)),
            pw.Text(v.modePaiement,
                style: body.copyWith(fontWeight: pw.FontWeight.bold)),
          ]),
        ),
        pw.Spacer(),
        pw.Divider(color: grey, thickness: 0.5),
        pw.Center(
          child: pw.Text(
              'Merci pour votre confiance — ANK GESTION',
              style: sub.copyWith(color: grey)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ventesFiltrees = _ventesFiltrees;
    final totalGeneral = ventesFiltrees.fold<double>(0, (s, v) => s + v.total);
    return Scaffold(
      backgroundColor: ArgonColors.background,
      drawer:             const ArgonDrawer(currentIndex: 5),
      bottomNavigationBar: const ArgonBottomNav(currentIndex: 0),
      appBar: AppBar(title: const Text('Historique des Ventes')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _rechercheCtrl,
              onChanged: (value) => setState(() => _recherche = value),
              decoration: InputDecoration(
                hintText: 'Rechercher par nom du client ou n° de facture',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _recherche.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Effacer la recherche',
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _rechercheCtrl.clear();
                          setState(() => _recherche = '');
                        },
                      ),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
              ),
            ),
          ),
          // Filtres dates
          ArgonCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: _datePicker('Du', _dateDebut, () => _pickDate(true))),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('—', style: ArgonTextStyles.body),
                ),
                Expanded(child: _datePicker('Au', _dateFin, () => _pickDate(false))),
                if (_dateDebut != null || _dateFin != null)
                  IconButton(
                    icon:      const Icon(Icons.clear_rounded,
                        color: ArgonColors.danger),
                    onPressed: () {
                      setState(() { _dateDebut = null; _dateFin = null; });
                      _load();
                    },
                  ),
              ],
            ),
          ),
          // Résumé
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Text('${ventesFiltrees.length} facture(s)',
                    style: ArgonTextStyles.label),
                const Spacer(),
                // ✅ Ariary
                Text(
                  'Total: ${formatAriary(totalGeneral)}',
                  style: const TextStyle(
                    color:      ArgonColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize:   13,
                  ),
                ),
              ],
            ),
          ),
          // Liste
          Expanded(
            child: _loading
                ? const ArgonLoading()
                : ventesFiltrees.isEmpty
                ? const ArgonEmptyState(
              icon:    Icons.receipt_long_outlined,
              message: 'Aucune facture ne correspond à cette recherche',
            )
                : ListView.builder(
              padding:     const EdgeInsets.only(bottom: 80),
              itemCount:   ventesFiltrees.length,
              itemBuilder: (_, i) => _buildVenteTile(ventesFiltrees[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _datePicker(String hint, DateTime? date, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border:       Border.all(color: ArgonColors.light),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_rounded,
                size: 14, color: ArgonColors.secondary),
            const SizedBox(width: 6),
            Text(
              date != null ? _dFmt.format(date) : hint,
              style: ArgonTextStyles.body.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVenteTile(Vente v) {
    final isCredit = v.estCredit;
    return ArgonCard(
      onTap:   () => _showDetail(v),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              gradient: isCredit
                  ? ArgonColors.dangerGradient
                  : ArgonColors.successGradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isCredit
                  ? Icons.credit_card_rounded
                  : Icons.receipt_rounded,
              color: Colors.white, size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  v.clientNom ?? 'Client de passage',
                  style: ArgonTextStyles.heading3.copyWith(fontSize: 13),
                ),
                if (v.suiteDeId != null)
                  Text('Facture #${v.id} · Suite de #${v.suiteDeId}',
                      style: ArgonTextStyles.caption),
                Text(
                  v.dateVente != null
                      ? _dateFmt.format(DateTime.parse(v.dateVente!))
                      : '',
                  style: ArgonTextStyles.caption,
                ),
                ArgonBadge(
                  label: isCredit ? 'Crédit' : v.modePaiement,
                  color: isCredit
                      ? ArgonColors.danger
                      : ArgonColors.success,
                ),
              ],
            ),
          ),
          // Montant + bouton imprimer
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              // ✅ Ariary
              Text(
                formatAriary(v.total),
                style: const TextStyle(
                  color:      ArgonColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize:   13,
                ),
              ),
              if (v.suiteDeId != null)
                Text('Cumul : ${formatAriary(v.totalCumule)}',
                    style: ArgonTextStyles.caption),
              if (isCredit)
                Text(
                  'Reste: ${formatAriary(v.resteAPayer)}',
                  style: const TextStyle(
                      color: ArgonColors.danger, fontSize: 10),
                ),
              const SizedBox(height: 4),
              // ✅ Bouton imprimer sur chaque vente
              GestureDetector(
                onTap: () => _showDetail(v, imprimer: true),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color:        ArgonColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                        color: ArgonColors.primary.withOpacity(0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.print_rounded,
                          color: ArgonColors.primary, size: 12),
                      SizedBox(width: 4),
                      Text('Imprimer',
                          style: TextStyle(
                            color:      ArgonColors.primary,
                            fontSize:   10,
                            fontWeight: FontWeight.w600,
                          )),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDetail(Vente v, {bool imprimer = false}) async {
    final lignes = await _db.getLignesVente(v.id!);
    final items  = lignes.map(LigneVente.fromMap).toList();
    if (!mounted) return;

    if (imprimer) {
      await _imprimerVente(v, items);
      return;
    }

    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize:     0.92,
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
                  color: ArgonColors.light,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Facture #${v.id}',
                              style: ArgonTextStyles.heading2),
                          Text(
                            v.dateVente != null
                                ? _dateFmt.format(
                                DateTime.parse(v.dateVente!))
                                : '',
                            style: ArgonTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    // ✅ Bouton imprimer dans le détail
                    ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        await _imprimerVente(v, items);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ArgonColors.primary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      icon:  const Icon(Icons.print_rounded,
                          color: Colors.white, size: 16),
                      label: const Text('Imprimer',
                          style: TextStyle(
                              color: Colors.white, fontSize: 12)),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: ctrl,
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('Client: ${v.clientNom ?? 'Client de passage'}',
                        style: ArgonTextStyles.body),
                    Text('Mode: ${v.modePaiement}',
                        style: ArgonTextStyles.body),
                    if (v.commandePar?.isNotEmpty == true)
                      Text('Commande effectuée par : ${v.commandePar}',
                          style: ArgonTextStyles.body),
                    if (v.suiteDeId != null) ...[
                      Text('Suite de la facture #${v.suiteDeId}',
                          style: ArgonTextStyles.body),
                      Text('Montant précédent : ${formatAriaryComplet(v.montantPrecedent)}',
                          style: ArgonTextStyles.body),
                      Text('Total cumulé : ${formatAriaryComplet(v.totalCumule)} (informatif)',
                          style: ArgonTextStyles.body),
                    ],
                    const SizedBox(height: 12),
                    ...items.map((l) => ListTile(
                      dense: true,
                      title: Text(l.articleNom ?? '',
                          style: ArgonTextStyles.heading3
                              .copyWith(fontSize: 13)),
                      subtitle: Text(
                        // ✅ Ariary
                        '${l.prixUnitaire.toStringAsFixed(0)} Ar × ${_fmtQte(l.quantite)} ${l.unite ?? ''}'.trim(),
                        style: ArgonTextStyles.caption,
                      ),
                      trailing: Text(
                        '${l.sousTotal.toStringAsFixed(0)} Ar',
                        style: const TextStyle(
                          color:      ArgonColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )),
                    const Divider(),
                    if (v.remise > 0)
                      ListTile(
                        dense: true,
                        title: const Text('Remise'),
                        trailing: Text(
                          '- ${v.remise.toStringAsFixed(0)} Ar',
                          style: const TextStyle(
                              color: ArgonColors.danger),
                        ),
                      ),
                    ListTile(
                      title: const Text('TOTAL',
                          style: ArgonTextStyles.heading2),
                      // ✅ Ariary
                      trailing: Text(
                        '${v.total.toStringAsFixed(0)} Ar',
                        style: const TextStyle(
                          color:      ArgonColors.primary,
                          fontSize:   18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (v.estCredit)
                      ListTile(
                        dense: true,
                        title: const Text('Reste à payer',
                            style:
                            TextStyle(color: ArgonColors.danger)),
                        trailing: Text(
                          '${v.resteAPayer.toStringAsFixed(0)} Ar',
                          style: const TextStyle(
                            color:      ArgonColors.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// WIDGET CHOIX FORMAT
// ════════════════════════════════════════════════════════════════
class _FormatChooser extends StatefulWidget {
  final int           venteId;
  final void Function(String) onChoisir;

  const _FormatChooser({required this.venteId, required this.onChoisir});

  @override
  State<_FormatChooser> createState() => _FormatChooserState();
}

class _FormatChooserState extends State<_FormatChooser> {
  String _format = 'A4';

  static const List<Map<String, dynamic>> _formats = [
    {'label': 'A4',   'desc': '210 × 297 mm', 'icon': Icons.picture_as_pdf_rounded},
    {'label': 'A5',   'desc': '148 × 210 mm', 'icon': Icons.article_rounded},
    {'label': 'A6',   'desc': '105 × 148 mm', 'icon': Icons.note_rounded},
    {'label': '80mm', 'desc': 'Ticket 80 mm', 'icon': Icons.receipt_rounded},
    {'label': '70mm', 'desc': 'Ticket 70 mm', 'icon': Icons.receipt_long_rounded},
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.print_rounded, color: ArgonColors.primary),
            const SizedBox(width: 10),
            Text(
              'Imprimer #${widget.venteId.toString().padLeft(4, '0')}',
              style: ArgonTextStyles.heading2,
            ),
          ]),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap:   true,
            physics:      const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount:   3,
              crossAxisSpacing: 8,
              mainAxisSpacing:  8,
              childAspectRatio: 1.8,
            ),
            itemCount:   _formats.length,
            itemBuilder: (_, i) {
              final f        = _formats[i];
              final selected = _format == f['label'];
              return GestureDetector(
                onTap: () => setState(() => _format = f['label']),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected
                        ? ArgonColors.primary.withOpacity(0.1)
                        : Colors.grey.shade50,
                    border: Border.all(
                      color: selected
                          ? ArgonColors.primary
                          : Colors.grey.shade300,
                      width: selected ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(f['icon'] as IconData,
                          color: selected
                              ? ArgonColors.primary
                              : ArgonColors.secondary,
                          size: 20),
                      const SizedBox(height: 4),
                      Text(f['label'] as String,
                          style: TextStyle(
                            color:      selected
                                ? ArgonColors.primary
                                : ArgonColors.dark,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize:   12,
                          )),
                      Text(f['desc'] as String,
                          style: const TextStyle(
                              color:    ArgonColors.secondary,
                              fontSize: 9)),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annuler',
                    style: TextStyle(color: ArgonColors.secondary)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: () => widget.onChoisir(_format),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ArgonColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                icon:  const Icon(Icons.print_rounded,
                    color: Colors.white, size: 16),
                label: Text('Imprimer en $_format',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

// 1.75 -> "1,75" ; 2.0 -> "2" ; 0.5 -> "0,5"
String _fmtQte(double q) {
  final t = q.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
  return t.replaceAll('.', ',');
}
