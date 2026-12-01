/// Uygulama genelinde kullanılan veri modelleri.

enum Level { low, ok, high, unknown }

/// Kullanıcının eklediği bir ESP32 cihazı.
class DeviceConfig {
  DeviceConfig({
    required this.id,
    required this.name,
    required this.host,
    this.demo = false,
  });

  final String id;
  String name;
  String host; // IP veya host adı, örn. 192.168.1.50 ya da sera1.local
  final bool demo;

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'host': host, 'demo': demo};

  factory DeviceConfig.fromJson(Map<String, dynamic> j) => DeviceConfig(
        id: j['id'] as String,
        name: j['name'] as String,
        host: (j['host'] as String?) ?? '',
        demo: (j['demo'] as bool?) ?? false,
      );
}

/// Cihazdan gelen tek bir sensör okuması (/api/state).
class SensorReading {
  const SensorReading({
    required this.sensorId,
    this.temp,
    this.hum,
    this.ok = true,
  });

  final String sensorId;
  final double? temp;
  final double? hum;
  final bool ok;

  factory SensorReading.fromJson(Map<String, dynamic> j) => SensorReading(
        sensorId: j['id'] as String,
        temp: (j['temp'] as num?)?.toDouble(),
        hum: (j['hum'] as num?)?.toDouble(),
        ok: (j['ok'] as bool?) ?? true,
      );
}

class DeviceState {
  const DeviceState({
    required this.fetchedAt,
    required this.sensors,
    this.uptimeSec,
  });

  final DateTime fetchedAt;
  final List<SensorReading> sensors;
  final int? uptimeSec;
}

class HistoryPoint {
  const HistoryPoint(this.time, this.temp, this.hum);
  final DateTime time;
  final double temp;
  final double hum;
}

class AppSettings {
  const AppSettings({
    this.pollSeconds = 5,
    this.tempMin = 18,
    this.tempMax = 28,
    this.humMin = 50,
    this.humMax = 80,
  });

  final int pollSeconds;
  final double tempMin;
  final double tempMax;
  final double humMin;
  final double humMax;

  AppSettings copyWith({
    int? pollSeconds,
    double? tempMin,
    double? tempMax,
    double? humMin,
    double? humMax,
  }) =>
      AppSettings(
        pollSeconds: pollSeconds ?? this.pollSeconds,
        tempMin: tempMin ?? this.tempMin,
        tempMax: tempMax ?? this.tempMax,
        humMin: humMin ?? this.humMin,
        humMax: humMax ?? this.humMax,
      );

  Level tempLevel(double? v) => _level(v, tempMin, tempMax);
  Level humLevel(double? v) => _level(v, humMin, humMax);

  static Level _level(double? v, double lo, double hi) {
    if (v == null) return Level.unknown;
    if (v < lo) return Level.low;
    if (v > hi) return Level.high;
    return Level.ok;
  }
}
