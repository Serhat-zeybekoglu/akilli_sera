import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../models.dart';

/// Cihazla konuşan katman. Şimdilik HTTP; ileride MQTT eklenecekse
/// sadece bu arayüzü uygulayan yeni bir sınıf yazmak yeterli.
abstract class DeviceClient {
  Future<DeviceState> fetchState();

  /// Cihaz geçmiş kaydı sunmuyorsa (404) null döner.
  Future<List<HistoryPoint>?> fetchHistory(String sensorId, int hours);
}

class HttpDeviceClient implements DeviceClient {
  HttpDeviceClient(String host) : _authority = _normalize(host);

  final String _authority;

  static String _normalize(String host) {
    var h = host.trim().replaceFirst(RegExp(r'^https?://'), '');
    while (h.endsWith('/')) {
      h = h.substring(0, h.length - 1);
    }
    return h;
  }

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.http(_authority, path, query);

  @override
  Future<DeviceState> fetchState() async {
    final res =
        await http.get(_uri('/api/state')).timeout(const Duration(seconds: 4));
    if (res.statusCode != 200) {
      throw Exception('Cihaz HTTP ${res.statusCode} döndü');
    }
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final sensors = (j['sensors'] as List? ?? [])
        .map((e) => SensorReading.fromJson(e as Map<String, dynamic>))
        .toList();
    return DeviceState(
      fetchedAt: DateTime.now(),
      sensors: sensors,
      uptimeSec: (j['uptime'] as num?)?.toInt(),
    );
  }

  @override
  Future<List<HistoryPoint>?> fetchHistory(String sensorId, int hours) async {
    final res = await http
        .get(_uri('/api/history', {'sensor': sensorId, 'hours': '$hours'}))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw Exception('Cihaz HTTP ${res.statusCode} döndü');
    }
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final out = <HistoryPoint>[];
    for (final p in (j['points'] as List? ?? [])) {
      final a = p as List;
      out.add(HistoryPoint(
        DateTime.fromMillisecondsSinceEpoch((a[0] as num).toInt() * 1000),
        (a[1] as num).toDouble(),
        (a[2] as num).toDouble(),
      ));
    }
    return out;
  }
}

/// Donanım olmadan arayüzü denemek için sahte veri üretir.
class MockDeviceClient implements DeviceClient {
  MockDeviceClient(this.seed);
  final int seed;

  double _phase(DateTime t) =>
      math.sin((t.hour + t.minute / 60 - 9) / 24 * 2 * math.pi);

  double _temp(DateTime t) =>
      23 + 5 * _phase(t) + seed * 1.3 + 0.3 * math.sin(t.millisecondsSinceEpoch / 7000);

  double _hum(DateTime t) =>
      68 - 14 * _phase(t) - seed * 2 + 0.8 * math.sin(t.millisecondsSinceEpoch / 9000);

  @override
  Future<DeviceState> fetchState() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final now = DateTime.now();
    return DeviceState(
      fetchedAt: now,
      uptimeSec: 3600,
      sensors: [SensorReading(sensorId: 'sht35_0', temp: _temp(now), hum: _hum(now))],
    );
  }

  @override
  Future<List<HistoryPoint>?> fetchHistory(String sensorId, int hours) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final now = DateTime.now();
    final stepMin = hours <= 24 ? 5 : 30;
    final count = hours * 60 ~/ stepMin;
    final out = <HistoryPoint>[];
    for (var i = count; i >= 0; i--) {
      final t = now.subtract(Duration(minutes: i * stepMin));
      out.add(HistoryPoint(t, _temp(t), _hum(t)));
    }
    return out;
  }
}
