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

/// Reusable Figma Crimson Medical ID Card (used in Mode Siaga Nakes `Alert Acc` 144:5348 & QR Medical ID).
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
  });

  final String patientTitle;
  final String heartRateLabel;
  final String bloodType;
  final String allergies;
  final String conditions;
  final List<String> medications;
  final String? emergencyContact;
  final bool crimsonTheme;

  @override
  Widget build(BuildContext context) {
    final bg = crimsonTheme ? MedifirstColors.brandCrimson : MedifirstColors.bgSurface;
    final fg = crimsonTheme ? Colors.white : MedifirstColors.textPrimary;
    final sub = crimsonTheme ? const Color(0xFFFFDCDC) : MedifirstColors.textSecondary;

    Widget row(String label, String value) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 126,
              child: Text(
                label,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sub),
              ),
            ),
            Text(': ', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: fg)),
            Expanded(
              child: Text(
                value,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: fg),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: crimsonTheme ? null : Border.all(color: MedifirstColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            patientTitle,
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: fg),
          ),
          const SizedBox(height: 10),
          Divider(color: fg.withValues(alpha: 0.25), height: 1),
          const SizedBox(height: 10),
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
