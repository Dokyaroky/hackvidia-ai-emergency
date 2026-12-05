import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../medifirst_tokens.dart';

/// Responsive Medifirst Mobile Frame:
/// - Fullscreen native mobile layout on phones (width <= 520px)
/// - Centered 412px mobile viewport preview on desktop/web browsers so judges see an authentic mobile app.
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

/// Persistent 4-tab Bottom Navigation Bar shell matching the Medifirst flowcharts:
/// Beranda · Edukasi · Komunitas · Profil.
class MedifirstNavShell extends StatelessWidget {
  const MedifirstNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onTap,
        height: 68,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.health_and_safety_outlined),
            selectedIcon: Icon(Icons.health_and_safety_rounded),
            label: 'Edukasi',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Komunitas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
