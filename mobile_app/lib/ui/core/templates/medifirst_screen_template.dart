import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../medifirst_tokens.dart';
import '../widgets/medifirst_scaffold.dart';

/// Reusable Figma Gradient Text (`Edukasi`, `Tes Kesehatan`, `Profil`, Username on Profil).
class MedifirstGradientText extends StatelessWidget {
  const MedifirstGradientText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
    this.maxLines,
  });

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => MedifirstColors.brandGradient.createShader(
        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
      ),
      child: Text(
        text,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: maxLines != null ? TextOverflow.ellipsis : null,
        style: style.copyWith(color: Colors.white),
      ),
    );
  }
}

/// Reusable Figma Gradient Icon (used on Emergency Call white action buttons & active nav icons).
class MedifirstGradientIcon extends StatelessWidget {
  const MedifirstGradientIcon(
    this.icon, {
    super.key,
    this.size = 26,
  });

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => MedifirstColors.brandGradient.createShader(bounds),
      child: Icon(icon, size: size, color: Colors.white),
    );
  }
}

/// Reusable Figma horizontal Crimson -> Plum -> Medical Teal gradient divider line.
class MedifirstGradientDivider extends StatelessWidget {
  const MedifirstGradientDivider({
    super.key,
    this.height = 3.0,
    this.margin = EdgeInsets.zero,
  });

  final double height;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        gradient: MedifirstColors.brandGradient,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

/// Reusable Figma Crimson-to-Teal rounded progress bar (`BE-FAST`, `Quiz`, `Quiz Result Akurasi`).
class MedifirstGradientProgressBar extends StatelessWidget {
  const MedifirstGradientProgressBar({
    super.key,
    required this.progress,
    this.height = 7.0,
  });

  final double progress;
  final double height;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.04, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFE0E0E0),
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height: height,
            width: constraints.maxWidth * clamped,
            decoration: BoxDecoration(
              gradient: MedifirstColors.brandGradient,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        );
      },
    );
  }
}

/// Reusable Figma Sub-Screen Shell (`back` component):
/// - Exact solid Crimson `#9F0608` top bar with ONLY crisp white `<` back chevron on the left
///   (optional right action widget such as the Phone icon on Emergency Chat).
/// - Pure white `#FFFFFF` scrollable body.
/// - Optional persistent Figma Crimson->Teal Bottom Navigation Bar (`activeNavTab`).
class MedifirstSubScreenScaffold extends StatelessWidget {
  const MedifirstSubScreenScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.showHeaderTitle = false,
    this.showBackButton = true,
    this.onBack,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 24),
    this.scrollable = true,
    this.bottomBar,
    this.activeNavTab,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final bool showHeaderTitle;
  final bool showBackButton;
  final VoidCallback? onBack;
  final EdgeInsetsGeometry padding;
  final bool scrollable;
  final Widget? bottomBar;
  final int? activeNavTab;

  @override
  Widget build(BuildContext context) {
    final content = scrollable
        ? SingleChildScrollView(padding: padding, child: body)
        : Padding(padding: padding, child: body);

    return Scaffold(
      backgroundColor: MedifirstColors.bgCanvas,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Container(
          color: MedifirstColors.brandCrimson,
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 56,
              child: Row(
                children: <Widget>[
                  if (showBackButton)
                    IconButton(
                      tooltip: 'Kembali',
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      onPressed: onBack ??
                          () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go('/beranda');
                            }
                          },
                    )
                  else
                    const SizedBox(width: 16),
                  if (showHeaderTitle && title.isNotEmpty)
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  if (actions != null) ...actions!,
                  const SizedBox(width: 6),
                ],
              ),
            ),
          ),
        ),
      ),
      body: content,
      bottomNavigationBar: bottomBar ??
          (activeNavTab != null
              ? MedifirstBottomNavBar.forSubScreen(context, activeTab: activeNavTab!)
              : null),
    );
  }
}

/// Reusable Figma Section Header matching `Edukasi` and `Tes Kesehatan` (`20:10`):
/// Crimson icon on left + Gradient bold title + crisp subtitle + Crimson->Teal divider line.
class MedifirstSectionHeader extends StatelessWidget {
  const MedifirstSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Icon(icon, color: MedifirstColors.brandCrimson, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  MedifirstGradientText(
                    title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: MedifirstColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const MedifirstGradientDivider(height: 2.5),
      ],
    );
  }
}
