import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../ui.dart';
import '../widgets/history_chart.dart';

class _HistoryResult {
  _HistoryResult({this.points = const [], this.note, this.live = false});
  final List<HistoryPoint> points;
  final String? note;
  final bool live; // true: cihaz geçmişi yok, uygulamanın topladığı veri kullanılıyor
}

class SensorDetailScreen extends StatefulWidget {
  const SensorDetailScreen({super.key, required this.deviceId, required this.sensorId});
  final String deviceId;
  final String sensorId;

  @override
  State<SensorDetailScreen> createState() => _SensorDetailScreenState();
}

class _SensorDetailScreenState extends State<SensorDetailScreen> {
  int _hours = 24;
  bool _showTemp = true;
  late Future<_HistoryResult> _future;

  @override
  void initState() {
    super.initState();
    _future = _load(context.read<AppState>());
  }

  List<HistoryPoint> _live(AppState app) {
    final buf = app.liveBuffer[AppState.sensorKey(widget.deviceId, widget.sensorId)] ??
        const <HistoryPoint>[];
    final from = DateTime.now().subtract(Duration(hours: _hours));
    return buf.where((p) => p.time.isAfter(from)).toList();
  }

  Future<_HistoryResult> _load(AppState app) async {
    final d = app.deviceById(widget.deviceId);
    if (d == null) return _HistoryResult();
    try {
      final pts = await app.clientFor(d).fetchHistory(widget.sensorId, _hours);
      if (pts != null) return _HistoryResult(points: pts);
      return _HistoryResult(
        live: true,
        note: 'Cihaz geçmiş kaydı sunmuyor; uygulama açıkken toplanan veriler gösteriliyor.',
      );
    } catch (_) {
      return _HistoryResult(
        live: true,
        note: 'Cihaz geçmişi alınamadı; uygulama açıkken toplanan veriler gösteriliyor.',
      );
    }
  }

  void _reload() {
    setState(() {
      _future = _load(context.read<AppState>());
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final d = app.deviceById(widget.deviceId);
    if (d == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Cihaz bulunamadı')));
    }
    final cs = Theme.of(context).colorScheme;
    final name = app.sensorName(d, widget.sensorId);
    final st = app.lastState[d.id];
    SensorReading? r;
    for (final s in st?.sensors ?? const <SensorReading>[]) {
      if (s.sensorId == widget.sensorId) r = s;
    }
    final online = app.isOnline(d.id);
    final good = online && (r?.ok ?? false);
    final temp = good ? r?.temp : null;
    final hum = good ? r?.hum : null;
    final chartColor = _showTemp ? tempColor : humColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        actions: [
          IconButton(
            tooltip: 'Yeniden adlandır',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final v = await showRenameDialog(context, title: 'Sensörü yeniden adlandır', initial: name);
              if (v != null) app.renameSensor(d.id, widget.sensorId, v);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _reload();
          await _future;
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
              child: Text(
                '${d.name} • ${online ? 'Çevrimiçi' : 'Çevrimdışı'}'
                '${st != null ? ' • Son: ${hhmmss(st.fetchedAt)}' : ''}',
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    icon: Icons.thermostat,
                    label: 'Sıcaklık',
                    value: temp == null ? '—' : '${temp.toStringAsFixed(1)}°C',
                    level: app.settings.tempLevel(temp),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.water_drop,
                    label: 'Nem',
                    value: hum == null ? '—' : '%${hum.toStringAsFixed(1)}',
                    level: app.settings.humLevel(hum),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tileColor(context),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: true, label: Text('Sıcaklık')),
                      ButtonSegment(value: false, label: Text('Nem')),
                    ],
                    selected: {_showTemp},
                    onSelectionChanged: (s) => setState(() => _showTemp = s.first),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 6, label: Text('6 sa')),
                      ButtonSegment(value: 24, label: Text('24 sa')),
                      ButtonSegment(value: 168, label: Text('7 gün')),
                    ],
                    selected: {_hours},
                    onSelectionChanged: (s) {
                      _hours = s.first;
                      _reload();
                    },
                  ),
                  const SizedBox(height: 20),
                  FutureBuilder<_HistoryResult>(
                    future: _future,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const SizedBox(
                          height: 260,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final res = snap.data ?? _HistoryResult();
                      final pts = res.live ? _live(app) : res.points;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          HistoryChart(
                            points: pts,
                            showTemp: _showTemp,
                            hours: _hours,
                            color: chartColor,
                          ),
                          const SizedBox(height: 12),
                          _Stats(points: pts, showTemp: _showTemp),
                          if (res.note != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(res.note!,
                                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                            ),
                        ],
                      );
                    },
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.icon, required this.label, required this.value, required this.level});
  final IconData icon;
  final String label;
  final String value;
  final Level level;

  @override
  Widget build(BuildContext context) {
    final color = levelColor(level);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: tileColor(context), borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ]),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(levelLabel(level), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.points, required this.showTemp});
  final List<HistoryPoint> points;
  final bool showTemp;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();
    final v = points.map((p) => showTemp ? p.temp : p.hum).toList();
    final min = v.reduce((a, b) => a < b ? a : b);
    final max = v.reduce((a, b) => a > b ? a : b);
    final avg = v.reduce((a, b) => a + b) / v.length;
    final unit = showTemp ? '°' : '%';
    Widget cell(String label, double x) => Expanded(
          child: Column(children: [
            Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 2),
            Text('${x.toStringAsFixed(1)}$unit', style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        );
    return Row(children: [cell('En düşük', min), cell('Ortalama', avg), cell('En yüksek', max)]);
  }
}
