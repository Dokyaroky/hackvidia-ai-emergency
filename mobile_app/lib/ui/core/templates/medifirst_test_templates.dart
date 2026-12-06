import 'package:flutter/material.dart';

import '../medifirst_tokens.dart';
import 'medifirst_button_templates.dart';
import 'medifirst_screen_template.dart';

/// Reusable Figma Test Step Shell matching `befast_balance.png`, `befast_face.png`, `befast_time.png`:
/// - Giant Crimson `#9F0608` Test Title (`BE-FAST`, `Cek Dehidrasi`, `Metode SEPSIS`, etc.)
/// - Crimson Step Subtitle (`Balance (Keseimbangan)`, `Face (Wajah)`, etc.)
/// - Thick Crimson -> Plum -> Teal rounded progress bar
/// - Scrollable interactive step content
/// - Full-width Sky-Teal `#5FABC6` bordered CTA button (`Lanjut`)
class MedifirstTestStepTemplate extends StatelessWidget {
  const MedifirstTestStepTemplate({
    super.key,
    required this.testTitle,
    required this.stepSubtitle,
    required this.progress,
    required this.content,
    required this.primaryButtonLabel,
    required this.onPrimaryPressed,
    this.primaryButtonKey,
    this.primaryLoading = false,
    this.secondaryAction,
  });

  final String testTitle;
  final String stepSubtitle;
  final double progress;
  final Widget content;
  final String primaryButtonLabel;
  final VoidCallback? onPrimaryPressed;
  final Key? primaryButtonKey;
  final bool primaryLoading;
  final Widget? secondaryAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          testTitle,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: MedifirstColors.brandCrimson,
            height: 1.1,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          stepSubtitle,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: MedifirstColors.brandCrimson,
          ),
        ),
        const SizedBox(height: 10),
        MedifirstGradientProgressBar(progress: progress, height: 6.5),
        const SizedBox(height: 18),
        content,
        const SizedBox(height: 20),
        MedifirstTealPillButton(
          key: primaryButtonKey,
          label: primaryButtonLabel,
          loading: primaryLoading,
          onPressed: onPrimaryPressed,
        ),
        if (secondaryAction != null) ...<Widget>[
          const SizedBox(height: 10),
          secondaryAction!,
        ],
      ],
    );
  }
}

/// Reusable Figma Test Result Shell matching `befast_result.png` (`149:6220`):
/// - Giant Crimson title + full-width Crimson->Teal gradient divider
/// - Bold verdict text + numbered immediate clinical steps
/// - Soft-gray `#F0F0F0` rounded non-diagnostic disclaimer box with Crimson text
/// - Side-by-side bottom CTA row: Left gray `Nanti saja` (crimson text) + Right solid Crimson `Panggil SOS`
class MedifirstTestResultTemplate extends StatelessWidget {
  const MedifirstTestResultTemplate({
    super.key,
    required this.testTitle,
    required this.headline,
    required this.isHighRisk,
    required this.scoreBadgeLabel,
    required this.recommendedAction,
    required this.actionSteps,
    required this.sources,
    required this.disclaimer,
    required this.onDismiss,
    this.onCallSos,
    this.detailWidgets = const <Widget>[],
    this.extraAction,
  });

  final String testTitle;
  final String headline;
  final bool isHighRisk;
  final String scoreBadgeLabel;
  final String recommendedAction;
  final List<String> actionSteps;
  final List<String> sources;
  final String disclaimer;
  final VoidCallback onDismiss;
  final VoidCallback? onCallSos;
  final List<Widget> detailWidgets;
  final Widget? extraAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          testTitle,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: MedifirstColors.brandCrimson,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        const MedifirstGradientDivider(height: 5.5),
        const SizedBox(height: 16),

        // Status Hero Banner with Medifirst Mascot
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isHighRisk ? MedifirstColors.emergencySoft : MedifirstColors.brandSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isHighRisk ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
              width: 1.5,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset('assets/medifirst_icon.png', fit: BoxFit.contain),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: isHighRisk ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        scoreBadgeLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      headline,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isHighRisk ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        if (recommendedAction.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            recommendedAction,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: MedifirstColors.textPrimary,
              height: 1.45,
            ),
          ),
        ],

        if (actionSteps.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          const Text(
            'Segera:',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: MedifirstColors.textPrimary),
          ),
          const SizedBox(height: 6),
          for (int i = 0; i < actionSteps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 22,
                    child: Text(
                      '${i + 1}.',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      actionSteps[i],
                      style: const TextStyle(fontSize: 13, height: 1.42, color: MedifirstColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
        ],

        ...detailWidgets,

        if (sources.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: sources
                .map(
                  (s) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: MedifirstColors.brandSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      s,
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

        // Exact Figma Soft-Gray Disclaimer Box with Crimson Text (`befast_result.png`)
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: MedifirstColors.neutralCard,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            disclaimer.isEmpty
                ? 'Hasil ini hanya skrining awal dan bukan pengganti diagnosis dokter.'
                : disclaimer,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: MedifirstColors.brandCrimson,
              height: 1.4,
            ),
          ),
        ),

        if (extraAction != null) ...<Widget>[
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: extraAction!),
        ],

        // Exact Figma Bottom 2-Button Action Row (`Nanti saja` | `Panggil SOS`)
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: MedifirstNeutralButton(
                label: 'Nanti saja',
                textColor: MedifirstColors.brandCrimson,
                onPressed: onDismiss,
              ),
            ),
            if (onCallSos != null) ...<Widget>[
              const SizedBox(width: 12),
              Expanded(
                child: MedifirstCrimsonButton(
                  label: 'Panggil SOS',
                  onPressed: onCallSos,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
