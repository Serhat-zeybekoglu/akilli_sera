import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../ui.dart';
import '../widgets/sensor_tile.dart';
import 'devices_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: app.refreshAll,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(trDate(DateTime.now()),
                          style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
                      Text('Seram', style: tt.headlineLarge?.copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
              if (app.devices.isEmpty)
                SliverFillRemaining(hasScrollBody: false, child: _Empty(app: app))
              else
                for (final d in app.devices) ...[
                  SliverToBoxAdapter(child: _DeviceHeader(device: d)),
                  _SensorGrid(device: d),
                ],
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeviceHeader extends StatelessWidget {
  const _DeviceHeader({required this.device});
  final DeviceConfig device;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final online = app.isOnline(device.id);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: levelColor(online ? Level.ok : Level.unknown),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(device.name,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
          Text(online ? 'Çevrimiçi' : 'Çevrimdışı',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _SensorGrid extends StatelessWidget {
  const _SensorGrid({required this.device});
  final DeviceConfig device;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final st = app.lastState[device.id];
    if (st == null) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Text(app.lastError[device.id] ?? 'Bağlanılıyor…',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 160,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) => SensorTile(device: device, reading: st.sensors[i]),
          childCount: st.sensors.length,
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.eco_outlined, size: 56, color: cs.primary),
          const SizedBox(height: 16),
          Text('Henüz cihaz yok',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('ESP32 cihazınızın IP adresini ekleyin ya da demo verisiyle arayüzü deneyin.',
              textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
          const SizedBox(height: 20),
          FilledButton(onPressed: () => showDeviceForm(context), child: const Text('Cihaz ekle')),
          TextButton(onPressed: app.addDemoDevices, child: const Text('Demo verisiyle dene')),
        ],
      ),
    );
  }
}
