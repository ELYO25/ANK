import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/database.dart';
import '../models/article.dart';
import '../services/prevision_service.dart';
import '../services/recherche_service.dart';
import '../widgets/argon_card.dart';
import '../widgets/argon_drawer.dart';
import '../widgets/argon_bottom_nav.dart';

// ✅ Prévision (Random Forest) basée uniquement sur l'historique des ventes
class _PrevisionItem {
  final Article article;
  final double  moyenneJ;
  final double  prevJ;
  final double  prevSemaine;
  final double  prevMois;
  final String  tendance;
  final double  marge;
  final double  beneficeMois;
  final double? fiabilite;
  final bool    parForet;

  _PrevisionItem({
    required this.article,
    required this.moyenneJ,
    required this.prevJ,
    required this.prevSemaine,
    required this.prevMois,
    required this.tendance,
    required this.marge,
    required this.beneficeMois,
    required this.fiabilite,
    required this.parForet,
  });
}

// ✅ Top article basé sur le CA — sans référence au stock
class _TopArticleItem {
  final String nom;
  final double qteVendue;
  final double ca;
  final int    rang;

  _TopArticleItem({
    required this.nom,
    required this.qteVendue,
    required this.ca,
    required this.rang,
  });
}

class IaScreen extends StatefulWidget {
  const IaScreen({super.key});
  @override
  State<IaScreen> createState() => _IaScreenState();
}

class _IaScreenState extends State<IaScreen>
    with SingleTickerProviderStateMixin {
  final _db = DatabaseHelper.instance;
  late TabController _tabs;

  List<_PrevisionItem>  _previsions  = [];
  List<_TopArticleItem> _topArticles = [];
  final _rechercheArticleCtrl = TextEditingController();
  String _rechercheArticle = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _rechercheArticleCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final arts       = await _db.getArticles();
    final articles   = arts.map(Article.fromMap).toList();
    final stats      = await _db.getDashboardStats();

    // ── Prévisions (Random Forest sur tout l'historique) ───
    final lignes  = await _db.getVentesJournalieres();
    final parArt  = <int, Map<int, double>>{};
    final aujourdHui = DateTime.now();
    final finJour = DateTime.utc(aujourdHui.year, aujourdHui.month, aujourdHui.day)
        .difference(DateTime.utc(1970)).inDays;
    for (final l in lignes) {
      final d = DateTime.tryParse(l['jour'] as String? ?? '');
      if (d == null) continue;
      final jour = DateTime.utc(d.year, d.month, d.day)
          .difference(DateTime.utc(1970)).inDays;
      final m = parArt.putIfAbsent(l['article_id'] as int, () => {});
      m[jour] = (m[jour] ?? 0) + (l['qte'] as num).toDouble();
    }
    final series = <int, List<double>>{};
    final debuts = <int, int>{};
    parArt.forEach((id, jours) {
      final debut = jours.keys.reduce((a, b) => a < b ? a : b);
      final fin   = jours.keys.reduce((a, b) => a > b ? a : b);
      final last  = fin > finJour ? fin : finJour;
      series[id] = List<double>.generate(
          last - debut + 1, (i) => jours[debut + i] ?? 0);
      debuts[id] = debut;
    });
    final resultats = await PrevisionService.calculer(series, debuts);

    final previsions = <_PrevisionItem>[];
    for (final a in articles) {
      final r = resultats[a.id];
      if (r == null) continue;
      final marge = a.prixVente - a.prixAchat;
      previsions.add(_PrevisionItem(
        article:      a,
        moyenneJ:     r.moyenneJ,
        prevJ:        r.prevJ,
        prevSemaine:  r.prevSemaine,
        prevMois:     r.prevMois,
        tendance:     r.tendance,
        marge:        marge,
        beneficeMois: r.prevMois * marge,
        fiabilite:    r.fiabilite,
        parForet:     r.parForet,
      ));
    }
    // Trier par bénéfice attendu décroissant
    previsions.sort((a, b) => b.beneficeMois.compareTo(a.beneficeMois));

    // ── Top articles (depuis dashboard) ────────────────────
    final topData = List<Map<String, dynamic>>.from(
        stats['top_produits'] ?? []);
    final topArticles = topData.asMap().entries.map((e) {
      final p = e.value;
      return _TopArticleItem(
        nom:       p['nom'] as String? ?? '',
        qteVendue: (p['qte_vendue'] ?? 0).toDouble(),
        ca:        (p['ca'] ?? 0).toDouble(),
        rang:      e.key + 1,
      );
    }).toList();

    if (mounted) {
      setState(() {
        _previsions  = previsions;
        _topArticles = topArticles;
        _loading     = false;
      });
    }
  }

  String _tendanceLabel(String t) {
    switch (t) {
      case 'hausse': return '📈 En hausse';
      case 'baisse': return '📉 En baisse';
      default:       return '➡️ Stable';
    }
  }

  Color _tendanceColor(String t) {
    switch (t) {
      case 'hausse': return ArgonColors.success;
      case 'baisse': return ArgonColors.danger;
      default:       return ArgonColors.secondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:     ArgonColors.background,
      drawer:              const ArgonDrawer(currentIndex: 7),
      bottomNavigationBar: const ArgonBottomNav(currentIndex: 0),
      appBar: AppBar(
        title: const Text('Module IA'),
        bottom: TabBar(
          controller:           _tabs,
          labelColor:           Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor:       Colors.white,
          tabs: [
            Tab(text: 'Prévisions (${_previsions.length})'),
            Tab(text: 'Top Articles (${_topArticles.length})'),
          ],
        ),
        actions: [
          IconButton(
              icon:      const Icon(Icons.refresh_rounded, color: Colors.white),
              onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: ArgonColors.primary),
            SizedBox(height: 16),
            Text('Analyse IA en cours...', style: ArgonTextStyles.body),
          ],
        ),
      )
          : TabBarView(
        controller: _tabs,
        children: [
          _buildPrevisions(),
          _buildTopArticles(),
        ],
      ),
    );
  }

  // ── PRÉVISIONS ──────────────────────────────────────────────
  Widget _buildPrevisions() {
    final previsionsFiltrees = _previsions.where((prevision) {
      return RechercheService.correspond(
        [prevision.article.nom, prevision.article.reference],
        _rechercheArticle,
      );
    }).toList();
    return Column(
      children: [
        ArgonCard(
          gradient: ArgonColors.primaryGradient,
          padding:  const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Quoi commander — selon les bénéfices',
                        style: TextStyle(
                            color:      Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize:   16)),
                    Text(
                      '${previsionsFiltrees.length}/${_previsions.length} article(s) · Random Forest sur tout l\'historique',
                      style: TextStyle(
                          color:    Colors.white.withValues(alpha: 0.7),
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: TextField(
            controller: _rechercheArticleCtrl,
            onChanged: (value) => setState(() => _rechercheArticle = value),
            decoration: InputDecoration(
              hintText: 'Rechercher un article ou une référence',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _rechercheArticle.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer la recherche',
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _rechercheArticleCtrl.clear();
                        setState(() => _rechercheArticle = '');
                      },
                    ),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
            ),
          ),
        ),
        Expanded(
          child: previsionsFiltrees.isEmpty
              ? ArgonEmptyState(
                  icon: Icons.insights_outlined,
                  message: _previsions.isEmpty
                      ? 'Pas assez de données.\nFaites quelques ventes d\'abord.'
                      : 'Aucun article ne correspond à cette recherche.',
                )
              : ListView.builder(
            padding:     const EdgeInsets.only(bottom: 80),
            itemCount:   previsionsFiltrees.length,
            itemBuilder: (_, i) {
              final p = previsionsFiltrees[i];
              return ArgonCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(p.article.nom,
                              style: ArgonTextStyles.heading3
                                  .copyWith(fontSize: 14)),
                        ),
                        ArgonBadge(
                          label: _tendanceLabel(p.tendance),
                          color: _tendanceColor(p.tendance),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _prevCard('Demain',
                            '${p.prevJ.toStringAsFixed(1)} u',
                            ArgonColors.info),
                        const SizedBox(width: 8),
                        _prevCard('Semaine',
                            '${p.prevSemaine.toStringAsFixed(1)} u',
                            ArgonColors.primary),
                        const SizedBox(width: 8),
                        _prevCard('Mois',
                            '${p.prevMois.toStringAsFixed(1)} u',
                            ArgonColors.success),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Bénéfice attendu (30 j) : '
                      '${formatAriaryComplet(p.beneficeMois)}'
                      '  ·  marge ${formatAriaryComplet(p.marge)}/u',
                      style: const TextStyle(
                          color:      ArgonColors.success,
                          fontSize:   12,
                          fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'Moy/jour: ${p.moyenneJ.toStringAsFixed(2)} u · '
                      '${p.parForet ? 'Random Forest' : 'Profil des ventes (historique court)'}'
                      '${p.fiabilite != null ? ' · précision mesurée ${(p.fiabilite! * 100).round()}%' : ''}',
                      style: ArgonTextStyles.caption,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _prevCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color:        color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border:       Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 10, fontWeight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(value,
                style: TextStyle(
                    color: color, fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  // ── TOP ARTICLES ────────────────────────────────────────────
  Widget _buildTopArticles() {
    if (_topArticles.isEmpty) {
      return const ArgonEmptyState(
        icon:    Icons.bar_chart_rounded,
        message: 'Aucune vente ce mois.\nCommencez à vendre !',
      );
    }

    final colors = [
      ArgonColors.primary,
      ArgonColors.success,
      const Color(0xFFF59E0B),
      ArgonColors.info,
      ArgonColors.danger,
    ];

    return Column(
      children: [
        ArgonCard(
          gradient: ArgonColors.successGradient,
          padding:  const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.emoji_events_rounded,
                  color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Top Articles du Mois',
                        style: TextStyle(
                            color:      Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize:   16)),
                    Text(
                      '${_topArticles.length} meilleur(s) article(s)',
                      style: TextStyle(
                          color:    Colors.white.withValues(alpha: 0.7),
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding:     const EdgeInsets.only(bottom: 80),
            itemCount:   _topArticles.length,
            itemBuilder: (_, i) {
              final t     = _topArticles[i];
              final color = colors[i % colors.length];
              return ArgonCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    // Rang
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        color:        color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: color.withValues(alpha: 0.3)),
                      ),
                      child: Center(
                        child: Text(
                          '#${t.rang}',
                          style: TextStyle(
                            color:      color,
                            fontSize:   14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.nom,
                              style: ArgonTextStyles.heading3
                                  .copyWith(fontSize: 13)),
                          Text(
                            'Qté vendue: ${t.qteVendue.toStringAsFixed(0)} u',
                            style: ArgonTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatAriary(t.ca),
                          style: TextStyle(
                            color:      color,
                            fontSize:   13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text('CA mois',
                            style: TextStyle(
                                color:    ArgonColors.secondary,
                                fontSize: 9)),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}