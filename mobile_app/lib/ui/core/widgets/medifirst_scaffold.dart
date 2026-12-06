import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../medifirst_tokens.dart';

/// Responsive Medifirst Mobile Frame:
/// - Fullscreen native mobile layout on phones (width <= 540px)
/// - Centered 412px mobile viewport preview on desktop/web browsers.
class MedifirstViewportFrame extends StatelessWidget {
  const MedifirstViewportFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth <= 540) {
      return child;
    }
    return Container(
      color: const Color(0xFFE2E8F0),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      child: Container(
        width: 412,
        constraints: const BoxConstraints(maxHeight: 860),
        decoration: BoxDecoration(
          color: MedifirstColors.bgCanvas,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: MedifirstColors.darkSurface, width: 6),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: MedifirstColors.darkSurface.withValues(alpha: 0.22),
              blurRadius: 40,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

/// Persistent 4-tab Bottom Navigation Bar strictly matching Figma CONCEPTING (`navBar` 45:1534):
/// Signature Crimson (#9F0608) -> Medical Teal (#246F8A) horizontal gradient with white rounded active pill.
class MedifirstNavShell extends StatelessWidget {
  const MedifirstNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<({String label, IconData icon, IconData activeIcon})> _items =
      <({String label, IconData icon, IconData activeIcon})>[
    (label: 'Beranda', icon: Icons.home_outlined, activeIcon: Icons.home_rounded),
    (label: 'Edukasi', icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book_rounded),
    (label: 'Komunitas', icon: Icons.handshake_outlined, activeIcon: Icons.handshake_rounded),
    (label: 'Profil', icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded),
  ];

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = navigationShell.currentIndex;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          gradient: MedifirstColors.brandGradient,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 12,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 70,
            child: Row(
              children: List<Widget>.generate(_items.length, (int i) {
                final item = _items[i];
                final selected = i == current;
                return Expanded(
                  child: InkWell(
                    key: Key('nav_tab_${item.label.toLowerCase()}'),
                    onTap: () => _onTap(i),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: EdgeInsets.symmetric(
                          horizontal: selected ? 14 : 8,
                          vertical: selected ? 7 : 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              selected ? item.activeIcon : item.icon,
                              size: 24,
                              color: selected
                                  ? (i < 2 ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary)
                                  : Colors.white,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                color: selected
                                    ? (i < 2 ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary)
                                    : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
