import 'package:flutter/material.dart';

import '../medifirst_tokens.dart';
import '../widgets/common_widgets.dart';
import 'medifirst_button_templates.dart';
import 'medifirst_screen_template.dart';

/// Reusable Step Template replicating Figma's `BE-FAST` screening screen geometry:
/// Crimson title -> subtitle -> crimson-to-teal progress bar -> sensor/question body -> CTA.
/// Reused across B.E.F.A.S.T., Cek Dehidrasi, Metode SEPSIS, and C.A.U.T.I.O.N.
class MedifirstTestStepTemplate extends StatelessWidget {
  const MedifirstTestStepTemplate({
    super.key,
    required this.testTitle,
    required this.stepSubtitle,
    required this.progress,
    required this.content,
    this.primaryButtonLabel,
    this.onPrimaryPressed,
    this.primaryLoading = false,
    this.primaryButtonKey,
    this.secondaryWidget,
  });

  final String testTitle;
  final String stepSubtitle;
  final double progress;
  final Widget content;
  final String? primaryButtonLabel;
  final VoidCallback? onPrimaryPressed;
  final bool primaryLoading;
  final Key? primaryButtonKey;
  final Widget? secondaryWidget;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          testTitle,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: MedifirstColors.brandCrimson,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          stepSubtitle,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: MedifirstColors.brandCrimson,
          ),
        ),
        const SizedBox(height: 8),
        MedifirstGradientDivider(height: 5, progress: progress),
        const SizedBox(height: 16),
        content,
        if (primaryButtonLabel != null) ...<Widget>[
          const SizedBox(height: 18),
          MedifirstTealPillButton(
            key: primaryButtonKey,
            label: primaryButtonLabel!,
            onPressed: onPrimaryPressed,
            loading: primaryLoading,
          ),
        ],
        if (secondaryWidget != null) ...<Widget>[
          const SizedBox(height: 10),
          secondaryWidget!,
        ],
      ],
    );
  }
}

/// Reusable Screening Result Template matching Figma `BE-FAST Results` (149:6220 & 150:6308):
/// Mascot header + severity badge + explanation + numbered action steps + mandatory disclaimer
/// + side-by-side `Nanti saja` & `Panggil SOS` action row.
class MedifirstTestResultTemplate extends StatelessWidget {
  const MedifirstTestResultTemplate({
    super.key,
    required this.testTitle,
    required this.headline,
    required this.isHighRisk,
    required this.scoreBadgeLabel,
    required this.recommendedAction,
    required this.actionSteps,
    required this.disclaimer,
    this.detailWidgets = const <Widget>[],
    this.sources = const <String>[],
    this.onDismiss,
    this.onCallSos,
    this.extraAction,
  });

  final String testTitle;
  final String headline;
  final bool isHighRisk;
  final String scoreBadgeLabel;
  final String recommendedAction;
  final List<String> actionSteps;
  final String disclaimer;
  final List<Widget> detailWidgets;
  final List<String> sources;
  final VoidCallback? onDismiss;
  final VoidCallback? onCallSos;
  final Widget? extraAction;

  @override
  Widget build(BuildContext context) {
    final accent = isHighRisk ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          testTitle,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: MedifirstColors.brandCrimson,
          ),
        ),
        const SizedBox(height: 6),
        const MedifirstGradientDivider(height: 4),
        const SizedBox(height: 14),
        MedifirstCard(
          backgroundColor: isHighRisk ? MedifirstColors.emergencySoft : MedifirstColors.brandSoft,
          borderColor: accent,
          borderWidth: 1.5,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accent.withValues(alpha: 0.3)),
                ),
                child: Image.asset('assets/medifirst_icon.png', fit: BoxFit.contain),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SeverityBadge(label: scoreBadgeLabel, backgroundColor: accent),
                    const SizedBox(height: 6),
                    Text(
                      headline,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isHighRisk ? MedifirstColors.emergencyDarkText : MedifirstColors.brandHover,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          recommendedAction,
          style: const TextStyle(fontSize: 13, color: MedifirstColors.textPrimary, height: 1.45),
        ),
        ...detailWidgets,
        if (actionSteps.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          MedifirstCard(
            backgroundColor: MedifirstColors.neutralCard,
            borderColor: Colors.transparent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Langkah Penanganan Awal:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                for (int i = 0; i < actionSteps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '${i + 1}. ${actionSteps[i]}',
                      style: const TextStyle(fontSize: 12.5, height: 1.4, color: MedifirstColors.textPrimary),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (sources.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: sources
                .map(
                  (s) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: MedifirstColors.brandSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Sumber: $s',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: MedifirstColors.brandPrimary,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: MedifirstColors.neutralCard,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            disclaimer,
            style: const TextStyle(
              fontSize: 11.5,
              color: MedifirstColors.brandCrimson,
              fontWeight: FontWeight.w600,
              height: 1.38,
            ),
          ),
        ),
        if (extraAction != null) ...<Widget>[
          const SizedBox(height: 12),
          extraAction!,
        ],
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            if (onDismiss != null) ...<Widget>[
              Expanded(
                child: MedifirstNeutralButton(
                  label: 'Nanti saja',
                  onPressed: onDismiss,
                ),
              ),
              const SizedBox(width: 10),
            ],
            if (onCallSos != null)
              Expanded(
                child: MedifirstCrimsonButton(
                  label: 'Panggil SOS',
                  icon: Icons.sos_rounded,
                  onPressed: onCallSos,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
