import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api/device_client.dart';
import 'models.dart';
import 'ui.dart' show friendlyError;

/// Uygulamanın tüm durumu: cihazlar, isimler, son okumalar, ayarlar.
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState._(this._prefs);

  static const allowedPolls = [3, 5, 10, 30];

  final SharedPreferences _prefs;

  List<DeviceConfig> devices = [];
  AppSettings settings = const AppSettings();

  final Map<String, DeviceState> lastState = {}; // cihazId -> son durum
  final Map<String, String> lastError = {}; // cihazId -> hata (çevrimdışıysa)
  final Map<String, List<HistoryPoint>> liveBuffer = {}; // uygulama açıkken toplanan
  Map<String, String> _sensorNames = {};

  final Set<String> _busy = {};
  Timer? _timer;

  static Future<AppState> load() async {
    final s = AppState._(await SharedPreferences.getInstance());
    s._restore();
    s._start();
    return s;
  }

  // ---------- Kalıcı kayıt ----------

  void _restore() {
    final raw = _prefs.getString('devices');
    if (raw != null) {
      try {
        devices = (jsonDecode(raw) as List)
            .map((e) => DeviceConfig.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        devices = [];
      }
    }
    final names = _prefs.getString('sensorNames');
    if (names != null) {
      try {
        _sensorNames = (jsonDecode(names) as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, v as String));
      } catch (_) {}
    }
    final poll = _prefs.getInt('pollSeconds') ?? 5;
    settings = AppSettings(
      pollSeconds: allowedPolls.contains(poll) ? poll : 5,
      tempMin: _prefs.getDouble('tempMin') ?? 18,
      tempMax: _prefs.getDouble('tempMax') ?? 28,
      humMin: _prefs.getDouble('humMin') ?? 50,
      humMax: _prefs.getDouble('humMax') ?? 80,
    );
  }

  void _saveDevices() =>
      _prefs.setString('devices', jsonEncode(devices.map((d) => d.toJson()).toList()));

  void _saveNames() => _prefs.setString('sensorNames', jsonEncode(_sensorNames));

  void _saveSettings() {
    _prefs.setInt('pollSeconds', settings.pollSeconds);
    _prefs.setDouble('tempMin', settings.tempMin);
    _prefs.setDouble('tempMax', settings.tempMax);
    _prefs.setDouble('humMin', settings.humMin);
    _prefs.setDouble('humMax', settings.humMax);
  }

  // ---------- Yenileme (polling) ----------

  void _start() {
    WidgetsBinding.instance.addObserver(this);
    _restartTimer();
    refreshAll();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: settings.pollSeconds), (_) => refreshAll());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _restartTimer();
      refreshAll();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> refreshAll() async {
    await Future.wait(devices.map(_refresh));
  }

  Future<void> _refresh(DeviceConfig d) async {
    if (!_busy.add(d.id)) return;
    try {
      final st = await clientFor(d).fetchState();
      lastState[d.id] = st;
      lastError.remove(d.id);
      for (final r in st.sensors) {
        if (r.ok && r.temp != null && r.hum != null) {
          final buf = liveBuffer.putIfAbsent(sensorKey(d.id, r.sensorId), () => []);
          buf.add(HistoryPoint(st.fetchedAt, r.temp!, r.hum!));
          if (buf.length > 2000) buf.removeRange(0, buf.length - 2000);
        }
      }
    } catch (e) {
      lastError[d.id] = friendlyError(e);
    } finally {
      _busy.remove(d.id);
      notifyListeners();
    }
  }

  DeviceClient clientFor(DeviceConfig d) =>
      d.demo ? MockDeviceClient(devices.indexOf(d)) : HttpDeviceClient(d.host);

  bool isOnline(String deviceId) =>
      lastState.containsKey(deviceId) && !lastError.containsKey(deviceId);

  DeviceConfig? deviceById(String id) => devices.where((d) => d.id == id).firstOrNull;

  // ---------- Cihaz yönetimi ----------

  Future<void> addDevice({required String name, required String host, bool demo = false}) async {
    final d = DeviceConfig(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      host: host,
      demo: demo,
    );
    devices = [...devices, d];
    _saveDevices();
    notifyListeners();
    unawaited(_refresh(d));
  }

  Future<void> addDemoDevices() async {
    await addDevice(name: 'Sera 1 (demo)', host: '', demo: true);
    await addDevice(name: 'Sera 2 (demo)', host: '', demo: true);
  }

  void updateDevice(DeviceConfig d, {required String name, required String host}) {
    final hostChanged = d.host != host;
    d.name = name;
    d.host = host;
    if (hostChanged) {
      lastState.remove(d.id);
      lastError.remove(d.id);
    }
    _saveDevices();
    notifyListeners();
    unawaited(_refresh(d));
  }

  void removeDevice(DeviceConfig d) {
    devices = devices.where((x) => x.id != d.id).toList();
    lastState.remove(d.id);
    lastError.remove(d.id);
    _sensorNames.removeWhere((k, _) => k.startsWith('${d.id}/'));
    liveBuffer.removeWhere((k, _) => k.startsWith('${d.id}/'));
    _saveDevices();
    _saveNames();
    notifyListeners();
  }

  // ---------- Sensör isimleri ----------

  static String sensorKey(String deviceId, String sensorId) => '$deviceId/$sensorId';

  String sensorName(DeviceConfig d, String sensorId) {
    final custom = _sensorNames[sensorKey(d.id, sensorId)];
    if (custom != null && custom.trim().isNotEmpty) return custom;
    final list = lastState[d.id]?.sensors ?? const <SensorReading>[];
    final i = list.indexWhere((s) => s.sensorId == sensorId);
    return 'Sensör ${i < 0 ? 1 : i + 1}';
  }

  /// Boş isim verilirse varsayılan isme döner.
  void renameSensor(String deviceId, String sensorId, String name) {
    final key = sensorKey(deviceId, sensorId);
    if (name.trim().isEmpty) {
      _sensorNames.remove(key);
    } else {
      _sensorNames[key] = name.trim();
    }
    _saveNames();
    notifyListeners();
  }

  // ---------- Ayarlar ----------

  void updateSettings(AppSettings s) {
    final pollChanged = s.pollSeconds != settings.pollSeconds;
    settings = s;
    _saveSettings();
    if (pollChanged) _restartTimer();
    notifyListeners();
  }
}
