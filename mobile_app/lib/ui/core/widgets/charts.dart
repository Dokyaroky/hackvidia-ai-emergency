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

/// CustomPainter for the 1 km Emergency SOS Route & Nearby Responder Radar Map
/// strictly matching Figma `alert_acc.png` (`144:5348`): light street grid + translucent Medical Teal 1 km zone + pin.
class EmergencyRadarMap extends StatelessWidget {
  const EmergencyRadarMap({super.key, required this.locationLabel, this.height = 240});

  final String locationLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFFF3F4F6),
      ),
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: CustomPaint(painter: _RadarMapPainter())),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(999),
                boxShadow: const <BoxShadow>[
                  BoxShadow(color: Color(0x16000000), blurRadius: 6, offset: Offset(0, 2)),
                ],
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
    );
  }
}

class _RadarMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final blockPaint = Paint()..color = const Color(0xFFE9ECEF);
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke;
    final mainRoadPaint = Paint()
      ..color = const Color(0xFFD5DDE5)
      ..strokeWidth = 16
      ..style = PaintingStyle.stroke;

    canvas.drawRect(Rect.fromLTWH(size.width * 0.05, size.height * 0.14, size.width * 0.28, size.height * 0.22), blockPaint);
    canvas.drawRect(Rect.fromLTWH(size.width * 0.56, size.height * 0.16, size.width * 0.34, size.height * 0.24), blockPaint);
    canvas.drawRect(Rect.fromLTWH(size.width * 0.08, size.height * 0.52, size.width * 0.25, size.height * 0.30), blockPaint);
    canvas.drawRect(Rect.fromLTWH(size.width * 0.58, size.height * 0.54, size.width * 0.32, size.height * 0.26), blockPaint);

    canvas.drawLine(Offset(size.width * 0.44, 0), Offset(size.width * 0.39, size.height), mainRoadPaint);
    canvas.drawLine(Offset(0, size.height * 0.44), Offset(size.width, size.height * 0.49), roadPaint);
    canvas.drawLine(Offset(size.width * 0.72, 0), Offset(size.width * 0.78, size.height), roadPaint);

    // Translucent Figma Medical Teal (#246F8A) radar circle
    final target = Offset(size.width * 0.68, size.height * 0.34);
    canvas.drawCircle(
      target,
      size.height * 0.44,
      Paint()..color = MedifirstColors.brandPrimary.withValues(alpha: 0.40),
    );

    canvas.drawCircle(target, 11, Paint()..color = Colors.white);
    canvas.drawCircle(target, 7.5, Paint()..color = MedifirstColors.brandPrimary);

    final responder = Offset(size.width * 0.41, size.height * 0.56);
    canvas.drawCircle(responder, 9, Paint()..color = Colors.white);
    canvas.drawCircle(responder, 6, Paint()..color = const Color(0xFF2563EB));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// CustomPainter for the 8-second Arm Pronator Drift timeseries (Step A MediaPipe Pose).
class ArmDriftChart extends StatelessWidget {
  const ArmDriftChart({super.key, required this.samples});

  final List<ArmDriftSample> samples;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      width: double.infinity,
      decoration: BoxDecoration(
        color: MedifirstColors.darkSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(10),
      child: CustomPaint(
        painter: _ArmDriftChartPainter(samples),
      ),
    );
  }
}

class _ArmDriftChartPainter extends CustomPainter {
  _ArmDriftChartPainter(this.samples);

  final List<ArmDriftSample> samples;

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.length < 2) return;

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.5), gridPaint);

    double yMin = -0.35;
    double yMax = 0.35;
    for (final s in samples) {
      yMin = math.min(yMin, math.min(s.leftLevel, s.rightLevel) - 0.08);
      yMax = math.max(yMax, math.max(s.leftLevel, s.rightLevel) + 0.08);
    }
    final tMax = math.max(1.0, samples.last.tSec);

    double xOf(double t) => (t / tMax) * size.width;
    double yOf(double v) => size.height - ((v - yMin) / math.max(0.01, yMax - yMin)) * size.height;

    final leftPath = Path();
    final rightPath = Path();
    for (int i = 0; i < samples.length; i++) {
      final s = samples[i];
      final x = xOf(s.tSec);
      final yl = yOf(s.leftLevel);
      final yr = yOf(s.rightLevel);
      if (i == 0) {
        leftPath.moveTo(x, yl);
        rightPath.moveTo(x, yr);
      } else {
        leftPath.lineTo(x, yl);
        rightPath.lineTo(x, yr);
      }
    }

    canvas.drawPath(
      leftPath,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawPath(
      rightPath,
      Paint()
        ..color = MedifirstColors.emergencyRed
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _ArmDriftChartPainter oldDelegate) => oldDelegate.samples != samples;
}
