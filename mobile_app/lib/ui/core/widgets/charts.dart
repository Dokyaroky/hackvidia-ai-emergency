import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../domain/models/ai_models.dart';
import '../medifirst_tokens.dart';

/// CustomPainter rendering the Smartwatch IsolationForest HR/SpO2 + Anomaly timeline.
class WearableChart extends StatelessWidget {
  const WearableChart({super.key, required this.points});

  final List<WearablePoint> points;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 158,
      width: double.infinity,
      decoration: BoxDecoration(
        color: MedifirstColors.darkSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(10),
      child: CustomPaint(
        painter: _WearableChartPainter(points),
      ),
    );
  }
}

class _WearableChartPainter extends CustomPainter {
  _WearableChartPainter(this.points);

  final List<WearablePoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (int i = 1; i <= 3; i++) {
      final y = (size.height / 4) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final n = math.max(1, points.length - 1);
    double xOf(int idx) => (idx / n) * size.width;
    double yHr(double hr) => size.height - ((hr.clamp(40, 190) - 40) / 150) * size.height;
    double ySpo2(double s) => size.height - ((s.clamp(80, 100) - 80) / 20) * size.height;

    final hrPath = Path();
    final spo2Path = Path();

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final x = xOf(i);
      final yh = yHr(p.heartRateBpm);
      final ys = ySpo2(p.spo2Pct);
      if (i == 0) {
        hrPath.moveTo(x, yh);
        spo2Path.moveTo(x, ys);
      } else {
        hrPath.lineTo(x, yh);
        spo2Path.lineTo(x, ys);
      }
    }

    canvas.drawPath(
      spo2Path,
      Paint()
        ..color = const Color(0xFF22C55E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawPath(
      hrPath,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    final alertPaint = Paint()..color = MedifirstColors.emergencyRed;
    final supPaint = Paint()..color = const Color(0xFFF59E0B);

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final x = xOf(i);
      if (p.isAlert) {
        canvas.drawCircle(Offset(x, yHr(p.heartRateBpm)), 4.0, alertPaint);
      } else if (p.suppressedFalseAlarm) {
        canvas.drawCircle(Offset(x, yHr(p.heartRateBpm)), 3.2, supPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WearableChartPainter oldDelegate) => oldDelegate.points != points;
}

/// CustomPainter for the 1 km Emergency SOS Route & Nearby Responder Radar Map.
class EmergencyRadarMap extends StatelessWidget {
  const EmergencyRadarMap({super.key, required this.locationLabel});

  final String locationLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 185,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFDBEAFE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF93C5FD)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: CustomPaint(painter: _RadarMapPainter())),
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Radius 1 km · $locationLabel',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: MedifirstColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RadarMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.52);

    // Roads
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6;
    canvas.drawLine(Offset(0, center.dy), Offset(size.width, center.dy), roadPaint);
    canvas.drawLine(Offset(center.dx, 0), Offset(center.dx, size.height), roadPaint);

    // 1 km radar circle
    canvas.drawCircle(
      center,
      70,
      Paint()..color = MedifirstColors.brandPrimary.withValues(alpha: 0.12),
    );
    canvas.drawCircle(
      center,
      70,
      Paint()
        ..color = MedifirstColors.brandPrimary.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Responder 1 route line
    final r1 = Offset(size.width * 0.72, size.height * 0.25);
    final r2 = Offset(size.width * 0.27, size.height * 0.74);

    final routePaint = Paint()
      ..color = MedifirstColors.safeGreen
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke;
    final route = Path()
      ..moveTo(r1.dx, r1.dy)
      ..lineTo(center.dx, r1.dy)
      ..lineTo(center.dx, center.dy);
    canvas.drawPath(route, routePaint);

    void drawPin(Offset pos, Color color, double radius) {
      canvas.drawCircle(pos, radius + 3, Paint()..color = Colors.white);
      canvas.drawCircle(pos, radius, Paint()..color = color);
    }

    drawPin(r1, MedifirstColors.safeGreen, 7);
    drawPin(r2, MedifirstColors.brandPrimary, 6);
    drawPin(center, MedifirstColors.emergencyRed, 9);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
