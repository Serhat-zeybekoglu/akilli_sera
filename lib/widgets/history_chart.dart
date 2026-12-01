import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models.dart';
import '../ui.dart';

/// Çok sayıda noktayı grafik için ortalama alarak azaltır.
List<HistoryPoint> downsample(List<HistoryPoint> pts, int maxPoints) {
  if (pts.length <= maxPoints) return pts;
  final step = (pts.length / maxPoints).ceil();
  final out = <HistoryPoint>[];
  for (var i = 0; i < pts.length; i += step) {
    final slice = pts.sublist(i, math.min(i + step, pts.length));
    final ms = slice.map((p) => p.time.millisecondsSinceEpoch).reduce((a, b) => a + b) ~/ slice.length;
    final t = slice.map((p) => p.temp).reduce((a, b) => a + b) / slice.length;
    final h = slice.map((p) => p.hum).reduce((a, b) => a + b) / slice.length;
    out.add(HistoryPoint(DateTime.fromMillisecondsSinceEpoch(ms), t, h));
  }
  return out;
}

class HistoryChart extends StatelessWidget {
  const HistoryChart({
    super.key,
    required this.points,
    required this.showTemp,
    required this.hours,
    required this.color,
  });

  final List<HistoryPoint> points;
  final bool showTemp;
  final int hours;
  final Color color;

  String _label(DateTime t) => hours > 24 ? '${two(t.day)}.${two(t.month)}' : hhmm(t);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pts = downsample(points, 300);
    if (pts.length < 2) {
      return SizedBox(
        height: 220,
        child: Center(
          child: Text('Grafik için yeterli veri yok', style: TextStyle(color: cs.onSurfaceVariant)),
        ),
      );
    }

    final t0 = pts.first.time;
    final spots = [
      for (final p in pts) FlSpot(p.time.difference(t0).inSeconds / 60.0, showTemp ? p.temp : p.hum),
    ];
    var lo = spots.map((s) => s.y).reduce((a, b) => math.min(a, b));
    var hi = spots.map((s) => s.y).reduce((a, b) => math.max(a, b));
    if (hi - lo < 2) {
      lo -= 1;
      hi += 1;
    }
    lo = lo.floorToDouble();
    final yStep = ((hi - lo) / 4).ceilToDouble();
    final maxY = lo + yStep * 4;
    final xStep = math.max((spots.last.x / 4).ceilToDouble(), 1.0);
    final unit = showTemp ? '°' : '%';
    final labelStyle = TextStyle(fontSize: 11, color: cs.onSurfaceVariant);

    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: xStep * 4,
          minY: lo,
          maxY: maxY,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: yStep,
            getDrawingHorizontalLine: (v) =>
                FlLine(color: cs.outlineVariant.withValues(alpha: 0.5), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 34,
                interval: yStep,
                getTitlesWidget: (v, meta) => Text(v.toStringAsFixed(0), style: labelStyle),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: xStep,
                getTitlesWidget: (v, meta) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _label(t0.add(Duration(seconds: (v * 60).round()))),
                    style: labelStyle,
                  ),
                ),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touched) => touched
                  .map((s) => LineTooltipItem(
                        '${s.y.toStringAsFixed(1)}$unit\n${_label(t0.add(Duration(seconds: (s.x * 60).round())))}',
                        const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                      ))
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.2,
              color: color,
              barWidth: 2.5,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.12)),
            ),
          ],
        ),
      ),
    );
  }
}
