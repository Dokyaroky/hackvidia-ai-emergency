import 'package:flutter/material.dart';
import '../medifirst_tokens.dart';

class MedifirstCard extends StatelessWidget {
  const MedifirstCard({
    super.key,
    required this.child,
    this.backgroundColor = MedifirstColors.bgSurface,
    this.borderColor = MedifirstColors.borderDefault,
    this.borderWidth = 1.0,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
  });

  final Widget child;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(MedifirstRadius.card),
      side: BorderSide(color: borderColor, width: borderWidth),
    );
    final inner = SizedBox(
      width: double.infinity,
      child: Padding(padding: padding, child: child),
    );
    return Material(
      color: backgroundColor,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? inner
          : InkWell(
              onTap: onTap,
              child: inner,
            ),
    );
  }
}

class SeverityBadge extends StatelessWidget {
  const SeverityBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    this.textColor = Colors.white,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  factory SeverityBadge.forTriage(String triageLevel, {bool suggestSos = false}) {
    final label = triageLevel.replaceAll('_', ' ');
    if (suggestSos || triageLevel.contains('CRITICAL')) {
      return SeverityBadge(label: label, backgroundColor: MedifirstColors.emergencyRed);
    }
    if (triageLevel.contains('HIGH') || triageLevel.contains('MODERATE')) {
      return SeverityBadge(label: label, backgroundColor: MedifirstColors.warningAmber);
    }
    return SeverityBadge(label: label, backgroundColor: MedifirstColors.safeGreen);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(MedifirstRadius.pill),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: textColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class GiantSosButton extends StatefulWidget {
  const GiantSosButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback onPressed;
  final bool isLoading;

  @override
  State<GiantSosButton> createState() => _GiantSosButtonState();
}

class _GiantSosButtonState extends State<GiantSosButton> {
  bool _holding = false;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: <Widget>[
          GestureDetector(
            key: const Key('giant_sos_button'),
            onTap: widget.isLoading ? null : widget.onPressed,
            onLongPressStart: widget.isLoading ? null : (_) => setState(() => _holding = true),
            onLongPressEnd: (_) {
              if (_holding && !widget.isLoading) {
                setState(() => _holding = false);
                widget.onPressed();
              }
            },
            onLongPressCancel: () => setState(() => _holding = false),
            child: AnimatedScale(
              duration: const Duration(milliseconds: 140),
              scale: _holding ? 0.94 : 1.0,
              child: Container(
                width: 176,
                height: 176,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MedifirstColors.brandCrimson.withValues(alpha: _holding ? 0.22 : 0.12),
                ),
                padding: const EdgeInsets.all(14),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: MedifirstColors.brandCrimson,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: MedifirstColors.brandCrimson.withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: widget.isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              'SOS',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 40,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.8,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'DARURAT 1 KM',
                              style: TextStyle(
                                color: Color(0xFFFFDCDC),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ketuk atau tahan 3 detik untuk mengaktifkan SOS radius 1 km',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: MedifirstColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class XaiFactorBar extends StatelessWidget {
  const XaiFactorBar({
    super.key,
    required this.label,
    required this.percentage,
  });

  final String label;
  final double percentage;

  @override
  Widget build(BuildContext context) {
    final clamped = (percentage.clamp(0.0, 100.0)) / 100.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: MedifirstColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: MedifirstColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: clamped,
              minHeight: 6,
              backgroundColor: MedifirstColors.borderDefault,
              valueColor: const AlwaysStoppedAnimation<Color>(MedifirstColors.emergencyRed),
            ),
          ),
        ],
      ),
    );
  }
}

class ClinicalAlertBox extends StatelessWidget {
  const ClinicalAlertBox({
    super.key,
    required this.title,
    required this.detail,
  });

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: const BoxDecoration(
        color: MedifirstColors.emergencySoft,
        border: Border(left: BorderSide(color: MedifirstColors.emergencyRed, width: 3.5)),
        borderRadius: BorderRadius.horizontal(right: Radius.circular(8)),
      ),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(
            fontSize: 11.5,
            height: 1.4,
            color: MedifirstColors.emergencyDarkText,
          ),
          children: <TextSpan>[
            TextSpan(
              text: '$title: ',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            TextSpan(text: detail),
          ],
        ),
      ),
    );
  }
}

class SafetyDisclaimerText extends StatelessWidget {
  const SafetyDisclaimerText({super.key, this.text});

  final String? text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text ??
            'Medifirst adalah alat bantu skrining darurat dan BUKAN alat diagnosis medis. Dalam keadaan gawat darurat, segera tekan SOS atau hubungi PSC 119.',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          color: MedifirstColors.warningAmber,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
      ),
    );
  }
}
