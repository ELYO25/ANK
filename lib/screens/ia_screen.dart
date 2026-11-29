import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/database.dart';
import '../models/article.dart';
import '../widgets/argon_card.dart';
import '../widgets/argon_drawer.dart';
import '../widgets/argon_bottom_nav.dart';

// ✅ Prévision basée uniquement sur l'historique des ventes
class _PrevisionItem {
  final Article article;
  final double  moyenneJ;
  final double  prevJ;
  final double  prevSemaine;
  final double  prevMois;
  final String  tendance;

  _PrevisionItem({
    required this.article,
    required this.moyenneJ,
    required this.prevJ,
    required this.prevSemaine,
    required this.prevMois,
    required this.tendance,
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
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final arts       = await _db.getArticles();
    final articles   = arts.map(Article.fromMap).toList();
    final stats      = await _db.getDashboardStats();

    // ── Prévisions ─────────────────────────────────────────
    final previsions = <_PrevisionItem>[];
    for (final a in articles.take(20)) {
      if (a.id == null) continue;
      final historique =
      await _db.getHistoriqueVentesArticle(a.id!, jours: 30);
      if (historique.isEmpty) continue;

      final totalVendu = historique.fold<double>(
          0, (s, e) => s + (e['qte'] ?? 0).toDouble());
      final jours   = historique.length;
      final moyenne = jours > 0 ? totalVendu / jours : 0.0;

      previsions.add(_PrevisionItem(
        article:     a,
        moyenneJ:    moyenne,
        prevJ:       moyenne,
        prevSemaine: moyenne * 7,
        prevMois:    moyenne * 30,
        tendance:    _calculTendance(historique),
      ));
    }
    // Trier par volume prévu décroissant
    previsions.sort((a, b) => b.prevMois.compareTo(a.prevMois));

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

  String _calculTendance(List<Map<String, dynamic>> hist) {
    if (hist.length < 2) return 'stable';
    final first = (hist.first['qte'] ?? 0).toDouble();
    final last  = (hist.last['qte']  ?? 0).toDouble();
    if (last > first * 1.2) return 'hausse';
    if (last < first * 0.8) return 'baisse';
    return 'stable';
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
    if (_previsions.isEmpty) {
      return const ArgonEmptyState(
        icon:    Icons.insights_outlined,
        message: 'Pas assez de données.\nFaites quelques ventes d\'abord.',
      );
    }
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
                    const Text('Prévisions de demande',
                        style: TextStyle(
                            color:      Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize:   16)),
                    Text(
                      'Basé sur ${_previsions.length} article(s) — 30 derniers jours',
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
            itemCount:   _previsions.length,
            itemBuilder: (_, i) {
              final p = _previsions[i];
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
                      'Moy/jour: ${p.moyenneJ.toStringAsFixed(2)} u',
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