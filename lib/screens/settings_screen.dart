import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar'), centerTitle: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Section(
            title: 'Yenileme sıklığı',
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (final p in AppState.allowedPolls) ButtonSegment(value: p, label: Text('$p sn')),
              ],
              selected: {s.pollSeconds},
              onSelectionChanged: (v) => app.updateSettings(s.copyWith(pollSeconds: v.first)),
            ),
          ),
          _Section(
            title: 'Uygun sıcaklık aralığı',
            subtitle: '${s.tempMin.toStringAsFixed(1)}° – ${s.tempMax.toStringAsFixed(1)}°',
            child: RangeSlider(
              values: RangeValues(s.tempMin, s.tempMax),
              min: 0,
              max: 50,
              divisions: 100,
              onChanged: (v) => app.updateSettings(s.copyWith(tempMin: v.start, tempMax: v.end)),
            ),
          ),
          _Section(
            title: 'Uygun nem aralığı',
            subtitle: '%${s.humMin.toStringAsFixed(0)} – %${s.humMax.toStringAsFixed(0)}',
            child: RangeSlider(
              values: RangeValues(s.humMin, s.humMax),
              min: 0,
              max: 100,
              divisions: 100,
              onChanged: (v) => app.updateSettings(s.copyWith(humMin: v.start, humMax: v.end)),
            ),
          ),
          _Section(
            title: 'Demo',
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonal(
                onPressed: app.addDemoDevices,
                child: const Text('Demo cihazları ekle'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text('Akıllı Sera 0.1.0', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.subtitle});
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: tileColor(context), borderRadius: BorderRadius.circular(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
              if (subtitle != null)
                Text(subtitle!, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ]),
            const SizedBox(height: 8),
            child,
          ],
        ),
      );
}
