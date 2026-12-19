import 'dart:ui';
import 'package:flutter/material.dart';
import '../screens/articles_screen.dart';
import '../screens/categories_screen.dart';
import '../screens/clients_screen.dart';
import '../screens/ventes_screen.dart';
import '../screens/historique_screen.dart';
import '../screens/notes_screen.dart';
import '../screens/ia_screen.dart';
import '../screens/salaires_screen.dart';
import '../screens/sauvegarde_screen.dart';
import 'confirmation_sortie.dart';

class ArgonDrawer extends StatelessWidget {
  final int currentIndex;
  const ArgonDrawer({super.key, required this.currentIndex});

  static const List<_DrawerItem> _items = [
    _DrawerItem(icon: Icons.dashboard_rounded,     label: 'Dashboard',  index: 0),
    _DrawerItem(icon: Icons.inventory_2_rounded,   label: 'Articles',   index: 1),
    _DrawerItem(icon: Icons.category_rounded,      label: 'Catégories', index: 2),
    _DrawerItem(icon: Icons.people_rounded,        label: 'Clients',    index: 3),
    _DrawerItem(icon: Icons.point_of_sale_rounded, label: 'Vente',      index: 4),
    _DrawerItem(icon: Icons.receipt_long_rounded,  label: 'Historique', index: 5),
    _DrawerItem(icon: Icons.sticky_note_2_rounded, label: 'Notes',      index: 6),
    _DrawerItem(icon: Icons.auto_awesome_rounded,  label: 'IA',         index: 7),
    _DrawerItem(icon: Icons.badge_rounded,         label: 'Salaires',   index: 8),
    _DrawerItem(icon: Icons.backup_rounded,        label: 'Sauvegarde', index: 9),
  ];

  // Groupes pour séparateurs visuels
  static const _groups = [
    [0],          // Dashboard seul
    [1, 2],       // Catalogue
    [3, 4, 5],    // Commercial
    [6, 7, 8, 9],    // Outils
  ];

  void _navigate(BuildContext context, int index) {
    if (index == currentIndex) { Navigator.pop(context); return; }
    Navigator.pop(context);
    if (index == 0) {
      Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
      return;
    }
    Widget screen;
    switch (index) {
      case 1:  screen = const ArticlesScreen();   break;
      case 2:  screen = const CategoriesScreen(); break;
      case 3:  screen = const ClientsScreen();    break;
      case 4:  screen = const VentesScreen();     break;
      case 5:  screen = const HistoriqueScreen(); break;
      case 6:  screen = const NotesScreen();      break;
      case 7:  screen = const IaScreen();         break;
      case 8:  screen = const SalairesScreen();   break;
      case 9:  screen = const SauvegardeScreen(); break;
      default: return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ConfirmationSortie(child: screen)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w    = size.width * 0.75 > 280 ? 280.0 : size.width * 0.75;

    return Drawer(
      width:           w,
      backgroundColor: Colors.transparent,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              // ✅ Fond sombre glass — cohérent avec le dashboard
              gradient: const LinearGradient(
                colors: [Color(0xFF6A98C0), Color(0xFF4A7BA7)],
                begin:  Alignment.topCenter,
                end:    Alignment.bottomCenter,
              ),
              border: Border(
                right: BorderSide(
                  color: const Color(0xFFE8C872).withValues(alpha: 0.7),
                  width: 0.5,
                ),
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      children: _buildMenuItems(context),
                    ),
                  ),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Header avec logo glass ─────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
              color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: Row(
        children: [
          // Logo glass
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                width: 46, height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                    begin:  Alignment.topLeft,
                    end:    Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3)),
                ),
                child: const Center(
                  child: Text('A',
                      style: TextStyle(
                        color:      Colors.white,
                        fontSize:   22,
                        fontWeight: FontWeight.w800,
                      )),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('ANK',
                  style: TextStyle(
                    color:      Colors.white,
                    fontSize:   18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  )),
              Text('Gestion Commerciale',
                  style: TextStyle(
                    color:    Colors.white.withValues(alpha: 0.5),
                    fontSize: 10,
                  )),
            ],
          ),
        ],
      ),
    );
  }

  // ── Menu avec séparateurs par groupe ──────────────────────
  List<Widget> _buildMenuItems(BuildContext context) {
    final widgets = <Widget>[];
    final groupLabels = ['', 'Catalogue', 'Commercial', 'Outils'];

    for (int g = 0; g < _groups.length; g++) {
      // Label de groupe (sauf Dashboard)
      if (g > 0) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
            child: Text(
              groupLabels[g].toUpperCase(),
              style: TextStyle(
                color:    Colors.white.withValues(alpha: 0.3),
                fontSize: 9,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
          ),
        );
      }
      for (final idx in _groups[g]) {
        final item     = _items[idx];
        final selected = item.index == currentIndex;
        widgets.add(_buildMenuItem(context, item, selected));
      }
    }
    return widgets;
  }

  Widget _buildMenuItem(
      BuildContext context, _DrawerItem item, bool selected) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: selected ? 8 : 0,
              sigmaY: selected ? 8 : 0),
          child: Container(
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF4F46E5).withValues(alpha: 0.2)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: selected
                  ? Border.all(
                color: const Color(0xFF4F46E5).withValues(alpha: 0.4),
                width: 1,
              )
                  : null,
            ),
            child: ListTile(
              dense:        true,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 2),
              leading: Container(
                width: 32, height: 32,
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF4F46E5).withValues(alpha: 0.3)
                      : Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(item.icon,
                    color: selected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.5),
                    size: 18),
              ),
              title: Text(
                item.label,
                style: TextStyle(
                  color:      selected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.65),
                  fontSize:   13,
                  fontWeight: selected
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
              ),
              trailing: selected
                  ? Container(
                width: 6, height: 6,
                decoration: const BoxDecoration(
                  color:  Color(0xFF4F46E5),
                  shape:  BoxShape.circle,
                ),
              )
                  : null,
              onTap: () => _navigate(context, item.index),
            ),
          ),
        ),
      ),
    );
  }

  // ── Footer ─────────────────────────────────────────────────
  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
              color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              color:        Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.info_outline_rounded,
                color: Colors.white.withValues(alpha: 0.3), size: 14),
          ),
          const SizedBox(width: 10),
          Text(
            'ANK v2.5.3 — ELYO',
            style: TextStyle(
                color:    Colors.white.withValues(alpha: 0.3),
                fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem {
  final IconData icon;
  final String   label;
  final int      index;
  const _DrawerItem(
      {required this.icon, required this.label, required this.index});
}
