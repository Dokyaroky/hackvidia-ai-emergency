import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../medifirst_tokens.dart';

/// Centers the mobile experience cleanly at Figma's 440px width on wide desktop screens
/// while occupying full width on phones/tablets.
class MedifirstViewportFrame extends StatelessWidget {
  const MedifirstViewportFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 520) {
          return child;
        }
        return Container(
          color: const Color(0xFF0F172A),
          alignment: Alignment.center,
          child: Container(
            width: 440,
            height: constraints.maxHeight,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: MedifirstColors.bgCanvas,
              boxShadow: <BoxShadow>[
                BoxShadow(color: Color(0x55000000), blurRadius: 32, offset: Offset(0, 10)),
              ],
            ),
            child: child,
          ),
        );
      },
    );
  }
}

/// Persistent 4-Tab Medifirst Mobile Shell matching Figma `CONCEPTING` `navBar`:
/// Smooth horizontal Crimson (#9F0608) -> Plum -> Medical Teal (#246F8A) gradient bar
/// with a tall crisp white rounded active pill holding gradient-tinted icon & label.
class MedifirstNavShell extends StatelessWidget {
  const MedifirstNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MedifirstColors.bgCanvas,
      body: navigationShell,
      bottomNavigationBar: MedifirstBottomNavBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (idx) => navigationShell.goBranch(
          idx,
          initialLocation: idx == navigationShell.currentIndex,
        ),
      ),
    );
  }
}

/// Standalone reusable Figma Gradient Bottom Navigation Bar used on both the
/// 4 main tabs AND sub-screens (SOS Waiting, Alert Acc, BE-FAST, Topic, Profil Detail, Keanggotaan).
class MedifirstBottomNavBar extends StatelessWidget {
  const MedifirstBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const List<({String label, IconData icon, String route})> _items =
      <({String label, IconData icon, String route})>[
    (label: 'Beranda', icon: Icons.home_outlined, route: '/beranda'),
    (label: 'Edukasi', icon: Icons.book_outlined, route: '/edukasi'),
    (label: 'Komunitas', icon: Icons.handshake_outlined, route: '/komunitas'),
    (label: 'Profil', icon: Icons.person_outline_rounded, route: '/profil'),
  ];

  /// Helper for sub-screens outside the StatefulNavigationShell to show the exact same bar.
  static Widget forSubScreen(BuildContext context, {required int activeTab}) {
    return MedifirstBottomNavBar(
      currentIndex: activeTab,
      onTap: (idx) => context.go(_items[idx].route),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: MedifirstColors.brandGradient,
        boxShadow: <BoxShadow>[
          BoxShadow(color: Color(0x24000000), blurRadius: 10, offset: Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List<Widget>.generate(_items.length, (idx) {
              final item = _items[idx];
              final selected = currentIndex == idx;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: selected,
                  label: item.label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onTap(idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
                      decoration: BoxDecoration(
                        color: selected ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (selected)
                            ShaderMask(
                              shaderCallback: (bounds) => MedifirstColors.brandGradient.createShader(bounds),
                              child: Icon(item.icon, size: 28, color: Colors.white),
                            )
                          else
                            Icon(item.icon, size: 28, color: Colors.white),
                          const SizedBox(height: 2),
                          if (selected)
                            ShaderMask(
                              shaderCallback: (bounds) => MedifirstColors.brandGradient.createShader(bounds),
                              child: Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            )
                          else
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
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
    );
  }
}
