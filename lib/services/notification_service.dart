import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Indian/Antananarivo'));

    const androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings =
    InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    await _plugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestExactAlarmsPermission();

    _initialized = true;
  }

  void _onNotificationTap(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
  }

  AndroidNotificationDetails get _androidDetails =>
      const AndroidNotificationDetails(
        'ank_rappels',
        'Rappels ANK',
        channelDescription: 'Rappels et notifications ANK Gestion',
        importance:         Importance.max,
        priority:           Priority.high,
        enableVibration:    true,
        playSound:          true,
        icon:               '@mipmap/ic_launcher',
      );

  NotificationDetails get _details =>
      NotificationDetails(android: _androidDetails);

  Future<bool> planifierRappel({
    required int      id,
    required String   titre,
    required String   corps,
    required DateTime dateRappel,
  }) async {
    await init();
    if (dateRappel.isBefore(DateTime.now())) {
      debugPrint('⚠️ Date dans le passé: $dateRappel');
      return false;
    }
    try {
      final tzDate = tz.TZDateTime.from(dateRappel, tz.local);
      await _plugin.zonedSchedule(
        id,
        titre,
        corps,
        tzDate,
        _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        // ✅ Paramètre requis par certaines versions
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'note_$id',
      );
      debugPrint('✅ Rappel planifié: $titre à $dateRappel');
      return true;
    } catch (e) {
      debugPrint('❌ Erreur: $e');
      return false;
    }
  }

  Future<void> annulerRappel(int id) async {
    await _plugin.cancel(id);
  }

  Future<void> notifierMaintenant({
    required int    id,
    required String titre,
    required String corps,
  }) async {
    await init();
    await _plugin.show(id, titre, corps, _details, payload: 'note_$id');
  }

  Future<List<PendingNotificationRequest>> getRappelsEnAttente() async {
    await init();
    return _plugin.pendingNotificationRequests();
  }

  Future<void> annulerTous() async => _plugin.cancelAll();
}