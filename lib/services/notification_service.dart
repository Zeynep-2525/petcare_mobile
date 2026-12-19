import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/care_event.dart';

/// Bakım etkinlikleri için zamanlanmış yerel bildirimleri yönetir.
/// Uygulama genelinde tek örnek kullanılır: NotificationService.instance
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'care_reminders';
  static const String _channelName = 'Bakım Hatırlatmaları';
  static const String _channelDescription =
      'Aşı, veteriner, ilaç ve banyo hatırlatmaları';

  // Etkinlik id'leriyle (küçük sayılar) çakışmaması için sabit büyük bir numara
  static const int _testNotificationId = 900000000;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Servisi başlatır ve saat dilimini ayarlar. Birden fazla çağrılması zararsızdır;
  /// diğer metotlar zaten gerektiğinde bunu kendisi çağırır.
  Future<void> initialize() async {
    if (_initialized) return;

    // Bildirim eklentisi web'de çalışmaz; Chrome'da denerken uygulama çökmesin
    if (kIsWeb) return;

    tzdata.initializeTimeZones();
    // Uygulama Türkiye için hazırlandığı için saat dilimi sabit seçildi
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings);

    _initialized = true;
  }

  /// Bildirim iznini kontrol eder, yoksa ister (Android 13 ve sonrası için
  /// çalışma zamanı izni). İzin varsa true döner.
  Future<bool> requestPermission() async {
    await initialize();
    if (!_initialized) return false;

    final android = _android;
    if (android == null) return false;

    final enabled = await android.areNotificationsEnabled();
    if (enabled == true) return true;

    return await android.requestNotificationsPermission() ?? false;
  }

  /// Tam zamanlı alarm izni için sistem ayarlarını açar (isteğe bağlı).
  /// Bu izin olmadan bildirimler birkaç dakika gecikebilir.
  Future<void> requestExactAlarmPermission() async {
    await initialize();
    await _android?.requestExactAlarmsPermission();
  }

  /// Etkinliğin saatinde gösterilecek bildirimi kurar. Bildirim numarası olarak
  /// etkinliğin notificationId'si, yoksa id'si kullanılır.
  /// Kurulduysa true; izin yoksa, tarih geçmişse veya hata olursa false döner.
  Future<bool> scheduleNotification(CareEvent event) async {
    final notificationId = event.notificationId ?? event.id;
    if (notificationId == null) return false;
    if (!event.scheduledAt.isAfter(DateTime.now())) return false;

    final hasPermission = await requestPermission();
    if (!hasPermission) return false;

    final time = _formatTime(event.scheduledAt);
    final notes = event.notes;
    final body = (notes != null && notes.isNotEmpty)
        ? '${_typeLabel(event.type)} • $time\n$notes'
        : '${_typeLabel(event.type)} • $time';

    return _schedule(
      id: notificationId,
      title: event.title,
      body: body,
      when: event.scheduledAt,
    );
  }

  /// Verilen numaralı bekleyen bildirimi iptal eder.
  Future<void> cancelNotification(int notificationId) async {
    await initialize();
    if (!_initialized) return;
    await _plugin.cancel(notificationId);
  }

  /// Ayarlar ekranındaki demo butonu için 10 saniye sonrasına bildirim kurar.
  Future<bool> scheduleTestNotification() async {
    final hasPermission = await requestPermission();
    if (!hasPermission) return false;

    return _schedule(
      id: _testNotificationId,
      title: 'PetCare test bildirimi',
      body: 'Bildirimler çalışıyor.',
      when: DateTime.now().add(const Duration(seconds: 10)),
    );
  }

  Future<bool> _schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(when, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDescription,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: await _scheduleMode(),
      );
      return true;
    } catch (e) {
      debugPrint('NotificationService hatası: $e');
      return false;
    }
  }

  /// Tam zamanlı alarm izni varsa dakikası dakikasına, yoksa birkaç dakika
  /// sapmayla çalışan moda geçer. Böylece izin yokken uygulama hata vermez.
  Future<AndroidScheduleMode> _scheduleMode() async {
    final canExact = await _android?.canScheduleExactNotifications() ?? false;
    return canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  String _typeLabel(String type) {
    switch (type) {
      case CareEvent.typeVaccine:
        return 'Aşı';
      case CareEvent.typeVet:
        return 'Veteriner';
      case CareEvent.typeMedicine:
        return 'İlaç';
      case CareEvent.typeBath:
        return 'Banyo';
      default:
        return 'Bakım';
    }
  }

  String _formatTime(DateTime d) {
    final hour = d.hour.toString().padLeft(2, '0');
    final minute = d.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
} 