import 'package:flutter/material.dart';
import '../screens/articles_screen.dart';
import '../screens/ventes_screen.dart';
import '../screens/clients_screen.dart';
import '../core/theme.dart';
import 'argon_card.dart';
import 'confirmation_sortie.dart';

class ArgonBottomNav extends StatelessWidget {
  final int currentIndex;
  const ArgonBottomNav({super.key, required this.currentIndex});

  static const List<_NavItem> _items = [
    _NavItem(icon: Icons.dashboard_rounded,     label: 'Dashboard'),
    _NavItem(icon: Icons.inventory_2_rounded,   label: 'Articles'),
    _NavItem(icon: Icons.point_of_sale_rounded, label: 'Vente'),
    _NavItem(icon: Icons.people_rounded,        label: 'Clients'),
  ];

  Future<void> _onTap(BuildContext context, int index) async {
    if (index == currentIndex) return;
    final ok = await showArgonConfirm(
      context,
      title: 'Quitter cette page ?',
      message: 'Aller vers « ${_items[index].label} » ?',
      confirmLabel: 'Quitter',
      confirmColor: ArgonColors.primary,
    );
    if (ok != true || !context.mounted) return;
    if (index == 0) {
      Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
      return;
    }
    Widget screen;
    switch (index) {
      case 1:  screen = const ArticlesScreen(); break;
      case 2:  screen = const VentesScreen();   break;
      case 3:  screen = const ClientsScreen();  break;
      default: return;
    }
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder:        (_, __, ___) => ConfirmationSortie(child: screen),
        transitionDuration: const Duration(milliseconds: 200),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return ClipRect(
      child: Container(
          decoration: BoxDecoration(
            // ✅ Fond sombre glass — s'adapte au dashboard et aux autres écrans
            color: const Color(0xFF4A7BA7).withValues(alpha: 0.97),
            border: Border(
              top: BorderSide(
                color: const Color(0xFFE8C872).withValues(alpha: 0.7),
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 62,
              child: Row(
                children: _items.asMap().entries.map((e) {
                  final index    = e.key;
                  final item     = e.value;
                  final selected = index == currentIndex;
                  final itemW    = w / _items.length;

                  return GestureDetector(
                    onTap:    () => _onTap(context, index),
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(
                      width: itemW,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // ✅ Indicateur pill glass au dessus de l'icône
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve:    Curves.easeOutCubic,
                            height:   3,
                            width:    selected ? 28 : 0,
                            margin:   const EdgeInsets.only(bottom: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(2),
                              gradient: selected
                                  ? const LinearGradient(colors: [
                                Color(0xFF4F46E5),
                                Color(0xFF7C3AED),
                              ])
                                  : null,
                              color: selected ? null : Colors.transparent,
                            ),
                          ),
                          // ✅ Icône avec halo si sélectionnée
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            padding:  const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0xFFE8C872).withValues(alpha: 0.25)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: selected
                                  ? Border.all(
                                color: const Color(0xFFE8C872)
                                    .withValues(alpha: 0.4),
                                width: 1,
                              )
                                  : null,
                            ),
                            child: Icon(
                              item.icon,
                              size:  20,
                              color: selected
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize:   9,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: selected
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String   label;
  const _NavItem({required this.icon, required this.label});
}