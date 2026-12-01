import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/device_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../ui.dart';

/// Cihaz ekleme / düzenleme formunu açar.
Future<void> showDeviceForm(BuildContext context, {DeviceConfig? existing}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DeviceForm(existing: existing),
    );

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Cihazlar'), centerTitle: false),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDeviceForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Cihaz ekle'),
      ),
      body: app.devices.isEmpty
          ? const Center(child: Text('Henüz cihaz eklenmedi'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [for (final d in app.devices) _DeviceCard(device: d)],
            ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device});
  final DeviceConfig device;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final online = app.isOnline(device.id);
    final sensors = app.lastState[device.id]?.sensors ?? const <SensorReading>[];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: tileColor(context), borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: levelColor(online ? Level.ok : Level.unknown).withValues(alpha: 0.16),
              child: Icon(Icons.memory, color: levelColor(online ? Level.ok : Level.unknown)),
            ),
            title: Text(device.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              '${device.demo ? 'Demo cihazı' : device.host} • ${online ? 'Çevrimiçi' : 'Çevrimdışı'}',
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'edit') {
                  showDeviceForm(context, existing: device);
                } else if (v == 'delete') {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Cihaz silinsin mi?'),
                      content: Text('"${device.name}" ve sensör isimleri uygulamadan kaldırılır.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
                        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sil')),
                      ],
                    ),
                  );
                  if (ok == true) app.removeDevice(device);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                PopupMenuItem(value: 'delete', child: Text('Sil')),
              ],
            ),
          ),
          if (sensors.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  app.lastError[device.id] ?? 'Sensörler cihaza bağlanınca burada görünür.',
                  style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                ),
              ),
            ),
          for (final s in sensors)
            ListTile(
              dense: true,
              leading: const Icon(Icons.device_thermostat),
              title: Text(app.sensorName(device, s.sensorId)),
              subtitle: Text(s.ok && s.temp != null && s.hum != null
                  ? '${s.sensorId} • ${s.temp!.toStringAsFixed(1)}° / %${s.hum!.toStringAsFixed(0)}'
                  : '${s.sensorId} • okunamıyor'),
              trailing: IconButton(
                tooltip: 'Yeniden adlandır',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final v = await showRenameDialog(
                    context,
                    title: 'Sensörü yeniden adlandır',
                    initial: app.sensorName(device, s.sensorId),
                  );
                  if (v != null) app.renameSensor(device.id, s.sensorId, v);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _DeviceForm extends StatefulWidget {
  const _DeviceForm({this.existing});
  final DeviceConfig? existing;

  @override
  State<_DeviceForm> createState() => _DeviceFormState();
}

class _DeviceFormState extends State<_DeviceForm> {
  late final TextEditingController _name;
  late final TextEditingController _host;
  bool _testing = false;
  String? _result;
  bool _resultOk = false;

  @override
  void initState() {
    super.initState();
    final n = context.read<AppState>().devices.length + 1;
    _name = TextEditingController(text: widget.existing?.name ?? 'Sera $n');
    _host = TextEditingController(text: widget.existing?.host ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _host.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _result = null;
    });
    try {
      final st = await HttpDeviceClient(_host.text).fetchState();
      if (!mounted) return;
      setState(() {
        _resultOk = true;
        _result = 'Bağlandı: ${st.sensors.length} sensör bulundu.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _resultOk = false;
        _result = friendlyError(e);
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  void _save() {
    final name = _name.text.trim();
    final host = _host.text.trim();
    if (name.isEmpty || host.isEmpty) {
      setState(() {
        _resultOk = false;
        _result = 'Cihaz adı ve adres boş olamaz.';
      });
      return;
    }
    final app = context.read<AppState>();
    if (widget.existing != null) {
      app.updateDevice(widget.existing!, name: name, host: host);
    } else {
      app.addDevice(name: name, host: host);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.existing == null ? 'Cihaz ekle' : 'Cihazı düzenle',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Cihaz adı', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _host,
              keyboardType: TextInputType.url,
              autocorrect: false,
              textCapitalization: TextCapitalization.none,
              decoration: const InputDecoration(
                labelText: 'IP adresi veya ad',
                hintText: '192.168.1.50',
                border: OutlineInputBorder(),
              ),
            ),
            if (_result != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_result!,
                    style: TextStyle(
                        color: _resultOk ? levelColor(Level.ok) : Theme.of(context).colorScheme.error)),
              ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _testing ? null : _test,
              child: Text(_testing ? 'Deneniyor…' : 'Bağlantıyı test et'),
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: _save, child: const Text('Kaydet')),
          ],
        ),
      ),
    );
  }
}
