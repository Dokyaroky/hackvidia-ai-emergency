import 'package:flutter/material.dart';

import '../medifirst_tokens.dart';

/// Primary Figma Sky-Teal `#5FABC6` Button with darker Medical Teal `#246F8A` border
/// (`Lanjut`, `Menunggu...`, Quiz options).
class MedifirstTealPillButton extends StatelessWidget {
  const MedifirstTealPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.fullWidth = true,
    this.darkTeal = false,
    this.pillShape = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool fullWidth;
  final bool darkTeal;
  final bool pillShape;

  @override
  Widget build(BuildContext context) {
    final bg = darkTeal ? MedifirstColors.brandPrimary : MedifirstColors.brandTealLight;
    final borderCol = darkTeal ? MedifirstColors.brandHover : MedifirstColors.brandPrimary;

    final btn = ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: Colors.white,
        disabledBackgroundColor: bg.withValues(alpha: 0.55),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(pillShape ? 999 : 14),
          side: BorderSide(color: borderCol, width: 2.0),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Readex Pro',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 19),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

/// Primary Figma Crimson `#9F0608` Button (`Panggil SOS`, `Keluar`, `Unggah`).
class MedifirstCrimsonButton extends StatelessWidget {
  const MedifirstCrimsonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final btn = ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: MedifirstColors.brandCrimson,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Readex Pro',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 19),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

/// Neutral Figma Gray Button (`Batalkan`, `Nanti saja`, `Oke!`, `Buang`).
class MedifirstNeutralButton extends StatelessWidget {
  const MedifirstNeutralButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.textColor = MedifirstColors.textPrimary,
    this.fullWidth = true,
    this.pillShape = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color textColor;
  final bool fullWidth;
  final bool pillShape;

  @override
  Widget build(BuildContext context) {
    final btn = ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: MedifirstColors.neutralInput,
        foregroundColor: textColor,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(pillShape ? 999 : 12),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Readex Pro',
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: onPressed,
      child: Text(label, textAlign: TextAlign.center),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}
