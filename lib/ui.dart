import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

// ---------- Tema (Apple Home / Google Home esintili) ----------

ThemeData buildTheme(Brightness b) {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF2E9E6B),
    brightness: b,
  );
  final light = b == Brightness.light;
  final bg = light ? const Color(0xFFF2F2F7) : Colors.black;
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: light ? Colors.white : const Color(0xFF1C1C1E),
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
    ),
  );
}

Color tileColor(BuildContext c) =>
    Theme.of(c).brightness == Brightness.light ? Colors.white : const Color(0xFF1C1C1E);

const tempColor = Color(0xFFFF7A45);
const humColor = Color(0xFF3B9EFF);

// ---------- Durum renkleri ----------

Color levelColor(Level l) => switch (l) {
      Level.ok => const Color(0xFF34C759),
      Level.low => const Color(0xFF0A84FF),
      Level.high => const Color(0xFFFF9F0A),
      Level.unknown => const Color(0xFF8E8E93),
    };

String levelLabel(Level l) => switch (l) {
      Level.ok => 'Uygun',
      Level.low => 'Düşük',
      Level.high => 'Yüksek',
      Level.unknown => 'Veri yok',
    };

Level worstLevel(Level a, Level b) {
  if (a == Level.unknown || b == Level.unknown) return Level.unknown;
  return a != Level.ok ? a : b;
}

// ---------- Tarih / saat ----------

const _aylar = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];
const _gunler = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];

String two(int n) => n.toString().padLeft(2, '0');
String hhmm(DateTime t) => '${two(t.hour)}:${two(t.minute)}';
String hhmmss(DateTime t) => '${hhmm(t)}:${two(t.second)}';
String trDate(DateTime d) => '${d.day} ${_aylar[d.month - 1]} ${_gunler[d.weekday - 1]}';

// ---------- Hata mesajları ----------

String friendlyError(Object e) {
  if (e is TimeoutException) return 'Cihaz yanıt vermedi (zaman aşımı)';
  if (e is SocketException || e is http.ClientException) {
    return 'Cihaza ulaşılamıyor. Telefon ve ESP32 aynı Wi‑Fi ağında mı?';
  }
  if (e is FormatException) return 'Geçersiz adres veya cihaz yanıtı';
  return e.toString().replaceFirst('Exception: ', '');
}

// ---------- İsim değiştirme penceresi ----------

/// İptal edilirse null, kaydedilirse yeni metni (boş olabilir) döndürür.
Future<String?> showRenameDialog(
  BuildContext context, {
  required String title,
  required String initial,
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(title: title, initial: initial),
    );

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.title, required this.initial});
  final String title;
  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
          controller: _c,
          autofocus: true,
          maxLength: 30,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Örn. Domates tablası'),
          onSubmitted: (v) => Navigator.pop(context, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () => Navigator.pop(context, _c.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      );
}
