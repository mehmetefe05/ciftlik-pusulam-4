import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models.dart';
import 'format.dart';

/// Günlük işler için telefon bildirimleri.
/// Saatler telefonun yerel saatine göre hesaplanıp UTC olarak planlanır.
class Notifier {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'gunluk_isler',
      'Günlük işler',
      channelDescription: 'Bugünün işleri için hatırlatmalar',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher'));
    await _plugin.initialize(settings);
    _ready = true;
  }

  /// Android 13 ve üstünde bildirim izni ister. İzin verildiyse true.
  static Future<bool> requestPermission() async {
    if (!_ready) await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  /// [feedReminder]: (saat "HH:mm", metin, bugün zaten girildi mi). Yemleme kaydı kullananlara akşam hatırlatması.
  static Future<void> rescheduleAll(List<TaskItem> tasks,
      {required bool enabled,
      required String todayIso,
      (String, String, bool)? feedReminder,
      List<(int, DateTime, String)> births = const []}) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      if (!enabled) return;
      final now = DateTime.now();
      for (final t in tasks) {
        if (t.id == null || t.time.isEmpty) continue;
        final parts = t.time.split(':');
        if (parts.length != 2) continue;
        final h = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (h == null || m == null) continue;

        DateTime when;
        if (t.repeat) {
          when = DateTime(now.year, now.month, now.day, h, m);
          // Bugün geçtiyse ya da bugün zaten yapıldıysa yarından başla.
          if (!when.isAfter(now) || t.doneDate == todayIso) when = when.add(const Duration(days: 1));
        } else {
          if (t.done) continue;
          final d = fromIso(t.date);
          when = DateTime(d.year, d.month, d.day, h, m);
          if (!when.isAfter(now)) continue;
        }
        await _plugin.zonedSchedule(
          t.id! % 900000,
          'Çiftlik Pusulam',
          '${t.time} · ${t.title}',
          tz.TZDateTime.from(when.toUtc(), tz.UTC),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: t.repeat ? DateTimeComponents.time : null,
        );
      }
      if (feedReminder != null) {
        final parts = feedReminder.$1.split(':');
        final h = int.tryParse(parts.first) ?? 20, m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
        var when = DateTime(now.year, now.month, now.day, h, m);
        if (!when.isAfter(now) || feedReminder.$3) when = when.add(const Duration(days: 1));
        await _plugin.zonedSchedule(
          900001,
          'Çiftlik Pusulam',
          feedReminder.$2,
          tz.TZDateTime.from(when.toUtc(), tz.UTC),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
      // Doğum öncesi hatırlatmalar: o gün sabah 9'da
      for (final (id, day, text) in births) {
        final when = DateTime(day.year, day.month, day.day, 9);
        if (!when.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id,
          'Çiftlik Pusulam',
          text,
          tz.TZDateTime.from(when.toUtc(), tz.UTC),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {
      // Planlama hatası uygulamayı durdurmasın.
    }
  }
}
