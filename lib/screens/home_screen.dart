import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../core/database.dart';
import '../widgets/argon_card.dart';
import '../widgets/argon_chart.dart';
import '../widgets/argon_drawer.dart';
import '../widgets/argon_bottom_nav.dart';
import 'articles_screen.dart';
import 'clients_screen.dart';
import 'historique_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _db = DatabaseHelper.instance;
  Map<String, dynamic>       _stats         = {};
  List<Map<String, dynamic>> _topClients    = [];
  List<Map<String, dynamic>> _clientsCredit = [];
  bool _loading = true;

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;

  final _dateFmt = DateFormat('EEEE d MMMM yyyy', 'fr_FR');

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _load();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  void _ouvrir(Widget ecran) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ecran));
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final stats = await _db.getDashboardStats();
    final top   = await _db.getTopClients(limit: 5);
    final cred  = await _db.getClientsCredit();
    if (mounted) {
      setState(() {
        _stats         = stats;
        _topClients    = top;
        _clientsCredit = cred;
        _loading       = false;
      });
      _animCtrl.forward(from: 0);
    }
  }

  static const _bg1  = Color(0xFF4A7BA7);
  static const _bg2  = Color(0xFF6A98C0);
  static const _orb1 = Color(0xFF4F46E5);
  static const _orb2 = Color(0xFF7C3AED);
  static const _orb3 = Color(0xFF0EA5E9);
  static const _orb4 = Color(0xFFE8C872);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor:        _bg1,
      drawer:             const ArgonDrawer(currentIndex: 0),
      bottomNavigationBar: const ArgonBottomNav(currentIndex: 0),
      body: Stack(
        children: [
          _buildBackground(),
          RefreshIndicator(
            color:     Colors.white,
            onRefresh: _load,
            child: CustomScrollView(
              physics: const ClampingScrollPhysics(),
              slivers: [
                _buildAppBar(),
                if (_loading)
                  const SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: 12),
                      _buildStatCards(),
                      const SizedBox(height: 8),
                      _buildVentesChart(),
                      _buildTopProduitsChart(),
                      _buildTopClients(),
                      if (_clientsCredit.isNotEmpty) _buildClientsCredit(),
                      const SizedBox(height: 100),
                    ]),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ✅ Orbes optimisés — 2 au lieu de 4
  Widget _buildBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_bg1, _bg2],
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -60, left: -60,
            child: _orb(_orb1, 220),
          ),
          Positioned(
            bottom: 200, right: 20,
            child: _orb(_orb4, 140),
          ),
        ],
      ),
    );
  }

  // ✅ Orbe simplifié — couleur unie au lieu de gradient
  Widget _orb(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.15),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight:   200,
      floating:         false,
      pinned:           true,
      backgroundColor:  Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation:        0,
      leading: Builder(
        builder: (ctx) => _glassIconBtn(
          icon:  Icons.menu_rounded,
          onTap: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      actions: [
        _glassIconBtn(
          icon:  Icons.notifications_outlined,
          onTap: _showNotifications,
          badge: _clientsCredit.isNotEmpty,
        ),
        const SizedBox(width: 4),
        _glassIconBtn(icon: Icons.refresh_rounded, onTap: _load),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 64, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _GlassPill(
                  child: Text(
                    _dateFmt.format(DateTime.now()),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 11,
                        fontWeight: FontWeight.w500),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Tableau de Bord',
                    style: TextStyle(
                      color:      Colors.white,
                      fontSize:   28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    )),
                const SizedBox(height: 4),
                Text(
                  'Bonjour 👋  — Voici votre résumé',
                  style: TextStyle(
                      color:    Colors.white.withValues(alpha: 0.6),
                      fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassIconBtn({
    required IconData     icon,
    required VoidCallback onTap,
    bool badge = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Stack(
          children: [
            _GlassContainer(
              width: 38, height: 38, borderRadius: 12,
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            if (badge)
              Positioned(
                top: 0, right: 0,
                child: Container(
                  width: 10, height: 10,
                  decoration: const BoxDecoration(
                      color: Color(0xFFEF4444), shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCards() {
    final caJour    = (_stats['ca_jour']    ?? 0).toDouble();
    final caSemaine = (_stats['ca_semaine'] ?? 0).toDouble();
    final caMois    = (_stats['ca_mois']    ?? 0).toDouble();
    final nbFact    =  _stats['nb_factures'] ?? 0;
    final nbArt     =  _stats['nb_articles'] ?? 0;
    final nbCli     =  _stats['nb_clients']  ?? 0;

    final cards = [
      _GlassStatData(
        title: "CA Aujourd'hui",
        value: formatAriary(caJour),
        sub:   '$nbFact facture(s)',
        icon:  Icons.today_rounded,
        color: _orb1,
        onTap: () => _ouvrir(const HistoriqueScreen()),
      ),
      _GlassStatData(
        title: 'CA Semaine',
        value: formatAriary(caSemaine),
        sub:   '7 derniers jours',
        icon:  Icons.date_range_rounded,
        color: _orb4,
        onTap: () => _ouvrir(const HistoriqueScreen()),
      ),
      _GlassStatData(
        title: 'CA Mois',
        value: formatAriary(caMois),
        sub:   DateFormat('MMMM', 'fr_FR').format(DateTime.now()),
        icon:  Icons.calendar_month_rounded,
        color: const Color(0xFFF59E0B),
        onTap: () => _ouvrir(const HistoriqueScreen()),
      ),
      _GlassStatData(
        title: 'Articles',
        value: '$nbArt',
        sub:   'en catalogue',
        icon:  Icons.inventory_2_rounded,
        color: _orb3,
        onTap: () => _ouvrir(const ArticlesScreen()),
      ),
      _GlassStatData(
        title: 'Clients',
        value: '$nbCli',
        sub:   '${_clientsCredit.length} crédit(s)',
        icon:  Icons.people_rounded,
        color: _orb2,
        onTap: () => _ouvrir(const ClientsScreen()),
      ),
      _GlassStatData(
        title: 'Crédits',
        value: '${_clientsCredit.length}',
        sub:   'non payés',
        icon:  Icons.credit_card_off_rounded,
        color: _clientsCredit.isNotEmpty
            ? const Color(0xFFEF4444)
            : _orb4,
        onTap: () => _ouvrir(const ClientsScreen()),
      ),
    ];

    final w    = MediaQuery.of(context).size.width;
    final cols = w < 500 ? 2 : 3;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: GridView.builder(
        shrinkWrap: true,
        physics:    const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount:   cols,
          crossAxisSpacing: 10,
          mainAxisSpacing:  10,
          childAspectRatio: w < 380 ? 1.15 : 1.3,
        ),
        itemCount:   cards.length,
        itemBuilder: (_, i) => _buildGlassStatCard(cards[i]),
      ),
    );
  }

  // ✅ Carte stat simplifiée
  Widget _buildGlassStatCard(_GlassStatData d) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap:    d.onTap,
      child: _buildGlassStatBody(d),
    );
  }

  Widget _buildGlassStatBody(_GlassStatData d) {
    return _GlassContainer(
      borderRadius: 20,
      padding:      const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color:        d.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(d.icon, color: d.color, size: 18),
          ),
          const Spacer(),
          Text(d.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color:      Colors.white,
                fontSize:   15,
                fontWeight: FontWeight.w800,
              )),
          const SizedBox(height: 2),
          Text(d.title,
              style: TextStyle(
                color:      Colors.white.withValues(alpha: 0.6),
                fontSize:   10,
              )),
          if (d.sub != null) ...[
            const SizedBox(height: 1),
            Text(d.sub!,
                style: TextStyle(
                    color:    d.color.withValues(alpha: 0.7),
                    fontSize: 9)),
          ],
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, {String? action, VoidCallback? onAction}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Text(title,
              style: const TextStyle(
                color:      Colors.white,
                fontSize:   16,
                fontWeight: FontWeight.w700,
              )),
          const Spacer(),
          if (action != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap:    onAction,
              child: _GlassPill(
                child: Text(action,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 11)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVentesChart() {
    final data = List<Map<String, dynamic>>.from(
        _stats['ventes_par_jour'] ?? []);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('📈 Ventes 7 jours'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: _GlassContainer(
            borderRadius: 20,
            padding:      const EdgeInsets.all(4),
            child: RepaintBoundary(
                child: ArgonLineChart(data: data, title: 'Ventes de la semaine')),
          ),
        ),
      ],
    );
  }

  Widget _buildTopProduitsChart() {
    final data = List<Map<String, dynamic>>.from(
        _stats['top_produits'] ?? []);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('🏆 Top Produits du Mois'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: _GlassContainer(
            borderRadius: 20,
            padding:      const EdgeInsets.all(4),
            child: RepaintBoundary(
                child: ArgonBarChart(data: data, title: 'Quantités vendues')),
          ),
        ),
        if (data.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: _GlassContainer(
              borderRadius: 20,
              padding:      EdgeInsets.zero,
              child: Column(
                children: data.asMap().entries.map((e) {
                  final idx    = e.key;
                  final p      = e.value;
                  final ca     = (p['ca'] ?? 0).toDouble();
                  final colors = [_orb1, _orb2, _orb3, _orb4];
                  final c      = colors[idx % colors.length];
                  return _glassTile(
                    onTap:    () => _ouvrir(const ArticlesScreen()),
                    title:    p['nom'] ?? '',
                    subtitle: 'Qté: ${p['qte_vendue']}',
                    trailing: Text(formatAriary(ca),
                        style: TextStyle(
                          color:      _orb4,
                          fontSize:   12,
                          fontWeight: FontWeight.w700,
                        )),
                    leading: Container(
                      width: 28, height: 28,
                      decoration: BoxDecoration(
                        color:        c.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: c.withValues(alpha: 0.4)),
                      ),
                      child: Center(
                        child: Text('${idx + 1}',
                            style: TextStyle(
                              color:      c,
                              fontSize:   11,
                              fontWeight: FontWeight.w800,
                            )),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTopClients() {
    if (_topClients.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('👥 Top Clients',
            action: 'Voir tout',
            onAction: () => _ouvrir(const ClientsScreen())),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: _GlassContainer(
            borderRadius: 20,
            padding:      EdgeInsets.zero,
            child: Column(
              children: _topClients.asMap().entries.map((e) {
                final idx = e.key;
                final c   = e.value;
                final tot = (c['total_achats'] ?? 0).toDouble();
                final nb  =  c['nb_achats']    ?? 0;
                final nom = (c['nom'] ?? '') as String;
                final initials = nom.trim().split(' ')
                    .map((s) => s.isNotEmpty ? s[0].toUpperCase() : '')
                    .take(2).join();
                final color = [_orb1, _orb2, _orb3, _orb4,
                  const Color(0xFFF59E0B)][idx % 5];
                return _glassTile(
                  onTap:    () => _ouvrir(const ClientsScreen()),
                  title:    nom,
                  subtitle: '$nb achat(s)',
                  trailing: Text(formatAriary(tot),
                      style: const TextStyle(
                        color:      Colors.white,
                        fontSize:   12,
                        fontWeight: FontWeight.w700,
                      )),
                  leading: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.2),
                      border: Border.all(
                          color: color.withValues(alpha: 0.5)),
                    ),
                    child: Center(
                      child: Text(initials,
                          style: TextStyle(
                            color:      color,
                            fontSize:   12,
                            fontWeight: FontWeight.w800,
                          )),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClientsCredit() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('🔴 Crédits Non Payés'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: _GlassContainer(
            borderRadius: 20,
            padding:      EdgeInsets.zero,
            child: Column(
              children: _clientsCredit.take(5).map((c) {
                final solde   = (c['solde_credit'] ?? 0).toDouble();
                final dvStr   = c['derniere_vente']?.toString() ?? '';
                bool enRetard = false;
                if (dvStr.isNotEmpty) {
                  final d = DateTime.tryParse(dvStr);
                  if (d != null) {
                    enRetard = DateTime.now().difference(d).inDays > 7;
                  }
                }
                final color = enRetard
                    ? const Color(0xFFEF4444)
                    : const Color(0xFFF59E0B);
                return _glassTile(
                  onTap:     () => _ouvrir(const ClientsScreen()),
                  icon:      Icons.person_rounded,
                  iconColor: color,
                  title:     c['nom'] ?? '',
                  subtitle:  enRetard ? '⚠️ Retard > 1 semaine' : 'Crédit en cours',
                  trailing: Column(
                    mainAxisAlignment:  MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(formatAriaryComplet(solde),
                          style: TextStyle(
                            color:      color,
                            fontSize:   12,
                            fontWeight: FontWeight.w700,
                          )),
                      Text('à payer',
                          style: TextStyle(
                              color:    Colors.white.withValues(alpha: 0.4),
                              fontSize: 9)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _glassTile({
    IconData?  icon,
    Color?     iconColor,
    double     iconSize = 18,
    required String title,
    String?    subtitle,
    Widget?    trailing,
    Widget?    leading,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap:    onTap,
      child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          leading ?? (icon != null
              ? Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color:        (iconColor ?? Colors.white)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon,
                      color: iconColor ?? Colors.white, size: iconSize),
                )
              : const SizedBox(width: 36)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                      color:      Colors.white,
                      fontSize:   13,
                      fontWeight: FontWeight.w600,
                    )),
                if (subtitle != null)
                  Text(subtitle,
                      style: TextStyle(
                          color:    Colors.white.withValues(alpha: 0.5),
                          fontSize: 11)),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    ));
  }

  void _showNotifications() {
    final credit = _clientsCredit.length;
    showModalBottomSheet(
      context:         context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
          decoration: BoxDecoration(
            color:        const Color(0xFF16204F),
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24)),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.2)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize:       MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Notifications',
                  style: TextStyle(
                    color:      Colors.white,
                    fontSize:   18,
                    fontWeight: FontWeight.w700,
                  )),
              const SizedBox(height: 16),
              if (credit > 0)
                _notifTile(
                  icon:     Icons.credit_card_off_rounded,
                  color:    const Color(0xFFEF4444),
                  title:    '$credit client(s) avec crédit impayé',
                  subtitle: 'Certains depuis plus d\'une semaine',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _ouvrir(const ClientsScreen());
                  },
                ),
              if (credit == 0)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Aucune notification 🎉',
                        style: TextStyle(color: Colors.white70)),
                  ),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
    );
  }

  Widget _notifTile({
    required IconData icon,
    required Color    color,
    required String   title,
    required String   subtitle,
    VoidCallback?     onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap:    onTap,
      child: Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color:        color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color:      Colors.white,
                        fontSize:   13,
                        fontWeight: FontWeight.w600)),
                Text(subtitle,
                    style: TextStyle(
                        color:    Colors.white.withValues(alpha: 0.5),
                        fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    ));
  }
}

// ════════════════════════════════════════════════════════════════
// COMPOSANTS GLASS — ✅ Optimisés
// ════════════════════════════════════════════════════════════════

// ✅ Sans BackdropFilter : le flou ralentissait le défilement
// sur les appareils modestes (fond uni, rendu identique).
class _GlassContainer extends StatelessWidget {
  final Widget  child;
  final double  borderRadius;
  final EdgeInsetsGeometry padding;
  final double? width;
  final double? height;

  const _GlassContainer({
    required this.child,
    this.borderRadius = 16,
    this.padding      = const EdgeInsets.all(14),
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width:   width,
      height:  height,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
            color: Colors.white.withValues(alpha: 0.18), width: 1.0),
        color: Colors.white.withValues(alpha: 0.08),
      ),
      child: child,
    );
  }
}

class _GlassPill extends StatelessWidget {
  final Widget child;
  final Color? color;
  const _GlassPill({required this.child, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color:        (color ?? Colors.white).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: child,
    );
  }
}

class _GlassStatData {
  final String   title;
  final String   value;
  final String?  sub;
  final IconData icon;
  final Color    color;
  final VoidCallback? onTap;
  const _GlassStatData({
    required this.title,
    required this.value,
    this.sub,
    required this.icon,
    required this.color,
    this.onTap,
  });
}