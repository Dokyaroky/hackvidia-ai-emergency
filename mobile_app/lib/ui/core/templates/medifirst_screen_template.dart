import 'package:flutter/material.dart';

import '../medifirst_tokens.dart';

/// Signature Figma Crimson (#9F0608) -> Medical Teal (#246F8A) horizontal divider bar.
class MedifirstGradientDivider extends StatelessWidget {
  const MedifirstGradientDivider({
    super.key,
    this.height = 3.5,
    this.progress = 1.0,
  });

  final double height;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: height,
        width: double.infinity,
        color: MedifirstColors.borderDefault,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: clamped,
          child: Container(
            height: height,
            decoration: const BoxDecoration(
              gradient: MedifirstColors.brandGradient,
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable Figma Sub-Screen Wrapper matching `back` (36:547):
/// Deep Crimson (#9F0608) AppBar with white back chevron + title + clean scrollable body.
class MedifirstSubScreenScaffold extends StatelessWidget {
  const MedifirstSubScreenScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.headerColor = MedifirstColors.brandCrimson,
    this.bottomBar,
    this.scrollable = true,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 24),
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Color headerColor;
  final Widget? bottomBar;
  final bool scrollable;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MedifirstColors.bgCanvas,
      appBar: AppBar(
        backgroundColor: headerColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: actions,
      ),
      body: scrollable
          ? SingleChildScrollView(padding: padding, child: body)
          : Padding(padding: padding, child: body),
      bottomNavigationBar: bottomBar,
    );
  }
}

/// Figma Section Header with icon + Crimson-Teal title accent + subtitle + gradient underline.
class MedifirstSectionHeader extends StatelessWidget {
  const MedifirstSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 22, color: MedifirstColors.brandCrimson),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) => MedifirstColors.brandGradient.createShader(bounds),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: 3),
          Text(
            subtitle!,
            style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
          ),
        ],
        const SizedBox(height: 7),
        const MedifirstGradientDivider(height: 2.5),
      ],
    );
  }
}
