import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../screens/sensor_detail_screen.dart';
import '../ui.dart';

/// Ana sayfadaki akıllı ev tarzı sensör kutusu.
/// Dokun: ayrıntı • Uzun bas: yeniden adlandır.
class SensorTile extends StatelessWidget {
  const SensorTile({super.key, required this.device, required this.reading});

  final DeviceConfig device;
  final SensorReading reading;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final online = app.isOnline(device.id);
    final valid = online && reading.ok && reading.temp != null && reading.hum != null;
    final level = valid
        ? worstLevel(app.settings.tempLevel(reading.temp), app.settings.humLevel(reading.hum))
        : Level.unknown;
    final accent = levelColor(level);
    final name = app.sensorName(device, reading.sensorId);

    return Material(
      color: tileColor(context),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => SensorDetailScreen(deviceId: device.id, sensorId: reading.sensorId),
        )),
        onLongPress: () async {
          final v = await showRenameDialog(
            context,
            title: 'Sensörü yeniden adlandır',
            initial: name,
          );
          if (v != null) app.renameSensor(device.id, reading.sensorId, v);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.thermostat, size: 20, color: accent),
                  ),
                  const Spacer(),
                  Text(
                    valid ? levelLabel(level) : (online ? 'Okunamıyor' : 'Çevrimdışı'),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: accent),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                valid ? '${reading.temp!.toStringAsFixed(1)}°' : '—',
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w600, height: 1.05),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(Icons.water_drop, size: 14, color: humColor),
                  const SizedBox(width: 4),
                  Text(
                    valid ? '%${reading.hum!.toStringAsFixed(0)}' : '—',
                    style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
