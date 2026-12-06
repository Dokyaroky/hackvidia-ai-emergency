import 'package:flutter/material.dart';

import '../medifirst_tokens.dart';
import '../widgets/common_widgets.dart';

/// Reusable History Row Card matching Figma `riwayatDilakukan` / `riwayatEdu` / `riwayatTES`.
class MedifirstHistoryCard extends StatelessWidget {
  const MedifirstHistoryCard({
    super.key,
    required this.title,
    required this.timestampLabel,
    required this.subtitle,
    this.badgeLabel,
    this.badgeColor = MedifirstColors.brandPrimary,
    this.icon = Icons.history_rounded,
    this.onTap,
  });

  final String title;
  final String timestampLabel;
  final String subtitle;
  final String? badgeLabel;
  final Color badgeColor;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MedifirstCard(
        backgroundColor: MedifirstColors.neutralCard,
        borderColor: MedifirstColors.borderDefault,
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: badgeColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (badgeLabel != null)
                        SeverityBadge(label: badgeLabel!, backgroundColor: badgeColor),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    timestampLabel,
                    style: const TextStyle(fontSize: 11, color: MedifirstColors.textMuted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary, height: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reusable Figma Crimson Medical ID Card strictly matching `alert_acc.png` (`144:5348`) & QR Medical ID.
class MedifirstMedicalIdCard extends StatelessWidget {
  const MedifirstMedicalIdCard({
    super.key,
    required this.patientTitle,
    required this.heartRateLabel,
    required this.bloodType,
    required this.allergies,
    required this.conditions,
    this.medications = const <String>[],
    this.emergencyContact,
    this.crimsonTheme = true,
    this.showEmergencyHeader = false,
  });

  final String patientTitle;
  final String heartRateLabel;
  final String bloodType;
  final String allergies;
  final String conditions;
  final List<String> medications;
  final String? emergencyContact;
  final bool crimsonTheme;
  final bool showEmergencyHeader;

  @override
  Widget build(BuildContext context) {
    final bg = crimsonTheme ? MedifirstColors.brandCrimson : MedifirstColors.bgSurface;
    final fg = crimsonTheme ? Colors.white : MedifirstColors.textPrimary;
    final sub = crimsonTheme ? const Color(0xFFFFE4E4) : MedifirstColors.textSecondary;

    Widget row(String label, String value) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 126,
              child: Text(
                label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: sub),
              ),
            ),
            Text(':  ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
            Expanded(
              child: Text(
                value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: crimsonTheme ? MedifirstColors.brandCrimsonDark : MedifirstColors.borderDefault,
          width: crimsonTheme ? 2.4 : 1.0,
        ),
        boxShadow: crimsonTheme
            ? const <BoxShadow>[
                BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6)),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (showEmergencyHeader) ...<Widget>[
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(Icons.warning_amber_rounded, color: Colors.white, size: 32),
                SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'Ada seseorang dalam\nkeadaan darurat!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(height: 2, color: MedifirstColors.brandCrimsonDark),
            const SizedBox(height: 12),
          ],
          Center(
            child: Text(
              patientTitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700, color: fg),
            ),
          ),
          const SizedBox(height: 12),
          if (!showEmergencyHeader) ...<Widget>[
            Divider(color: fg.withValues(alpha: 0.25), height: 1),
            const SizedBox(height: 10),
          ],
          row('Detak jantung', heartRateLabel),
          row('Golongan darah', bloodType),
          row('Riwayat alergi', allergies.isEmpty ? 'Tidak ada' : allergies),
          row('Penyakit bawaan', conditions.isEmpty ? 'Tidak ada' : conditions),
          if (medications.isNotEmpty) row('Obat kritis', medications.join(', ')),
          if (emergencyContact != null && emergencyContact!.isNotEmpty)
            row('Kontak darurat', emergencyContact!),
        ],
      ),
    );
  }
}
