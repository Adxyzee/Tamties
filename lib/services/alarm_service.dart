import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:vibration/vibration.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import '../models/alarm_model.dart';

final Int64List _vibrationPattern = Int64List.fromList([0, 500, 200, 500, 200, 500]);

class AlarmService {
  static final AlarmService _instance = AlarmService._internal();
  factory AlarmService() => _instance;
  AlarmService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  SharedPreferences? _prefs;
  List<AlarmModel> _alarms = [];
  Timer? _checkTimer;
  final StreamController<List<AlarmModel>> _alarmController =
      StreamController<List<AlarmModel>>.broadcast();

  Stream<List<AlarmModel>> get alarmStream => _alarmController.stream;
  List<AlarmModel> get alarms => List.unmodifiable(_alarms);

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();

    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/launcher_icon');
    const InitializationSettings initSettings =
        InitializationSettings(android: androidSettings);

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    final AndroidNotificationChannel alarmChannel = AndroidNotificationChannel(
      'tamties_alarm_channel',
      'Alarm Tamties',
      description: 'Notifikasi alarm pengingat siram & perawatan tanaman',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      vibrationPattern: _vibrationPattern,
      ledColor: const Color(0xFF2E7D32),
      enableLights: true,
    );
    await androidPlugin?.createNotificationChannel(alarmChannel);

    await _loadAlarms();
    await _rescheduleAllActive();
    _startPeriodicCheck();
  }

  Future<void> _loadAlarms() async {
    if (_prefs == null) return;
    final alarmsJson = _prefs!.getString('tamties_alarms') ?? '[]';
    final alarmsList = jsonDecode(alarmsJson) as List;
    _alarms = alarmsList.map((json) => AlarmModel.fromJson(json)).toList();
    _alarmController.add(_alarms);
  }

  Future<void> _saveAlarms() async {
    if (_prefs == null) return;
    final alarmsJson = jsonEncode(_alarms.map((a) => a.toJson()).toList());
    await _prefs!.setString('tamties_alarms', alarmsJson);
    _alarmController.add(List.unmodifiable(_alarms));
  }

  Future<void> _rescheduleAllActive() async {
    for (final alarm in _alarms) {
      if (alarm.isActive) await _scheduleNotification(alarm);
    }
  }

  Future<String> addAlarm({
    required TimeOfDay time,
    required String label,
    required List<int> days,
  }) async {
    final alarm = AlarmModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      time: time,
      label: label,
      days: days,
      isActive: true,
      createdAt: DateTime.now(),
    );
    _alarms.add(alarm);
    await _saveAlarms();
    await _scheduleNotification(alarm);
    return alarm.id;
  }

  Future<void> updateAlarm(AlarmModel alarm) async {
    final index = _alarms.indexWhere((a) => a.id == alarm.id);
    if (index != -1) {
      _alarms[index] = alarm;
      await _saveAlarms();
      await _cancelNotification(alarm.id);
      if (alarm.isActive) await _scheduleNotification(alarm);
    }
  }

  Future<void> toggleAlarm(String alarmId) async {
    final index = _alarms.indexWhere((a) => a.id == alarmId);
    if (index != -1) {
      final alarm = _alarms[index];
      _alarms[index] = alarm.copyWith(isActive: !alarm.isActive);
      await _saveAlarms();
      if (_alarms[index].isActive) {
        await _scheduleNotification(_alarms[index]);
      } else {
        await _cancelNotification(alarmId);
      }
    }
  }

  Future<void> deleteAlarm(String alarmId) async {
    _alarms.removeWhere((a) => a.id == alarmId);
    await _saveAlarms();
    await _cancelNotification(alarmId);
  }

  NotificationDetails _buildNotificationDetails(String label) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'tamties_alarm_channel',
        'Alarm Tamties',
        channelDescription: 'Notifikasi alarm pengingat siram & perawatan tanaman',
        importance: Importance.max,
        priority: Priority.max,
        enableVibration: true,
        vibrationPattern: _vibrationPattern,
        icon: '@mipmap/launcher_icon',
        color: const Color(0xFF2E7D32),
        colorized: true,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        autoCancel: true,
        ongoing: false,
        styleInformation: BigTextStyleInformation(
          'Saatnya merawat tanamanmu!',
          contentTitle: label,
        ),
      ),
    );
  }

  // FIX: pakai getNextTriggerTime() bukan getNextTriggerTimeForTimezone()
  Future<void> _scheduleNotification(AlarmModel alarm) async {
    final jakarta = tz.getLocation('Asia/Jakarta');
    final nowJakarta = tz.TZDateTime.now(jakarta);

    // getNextTriggerTime() sudah menghitung berdasarkan WIB di dalam model
    final nextTrigger = alarm.getNextTriggerTime();
    if (nextTrigger == null) return;

    final scheduledDate = tz.TZDateTime(
      jakarta,
      nextTrigger.year,
      nextTrigger.month,
      nextTrigger.day,
      alarm.time.hour,
      alarm.time.minute,
    );

    if (scheduledDate.isBefore(nowJakarta)) return;

    final notificationId = alarm.id.hashCode.abs() % 2147483647;

    await _notifications.zonedSchedule(
      notificationId,
      alarm.label,
      'Saatnya merawat tanamanmu!',
      scheduledDate,
      _buildNotificationDetails(alarm.label),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> _cancelNotification(String alarmId) async {
    final notificationId = alarmId.hashCode.abs() % 2147483647;
    await _notifications.cancel(notificationId);
  }

  void _startPeriodicCheck() {
    _checkTimer?.cancel();
    _checkTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkAndTriggerAlarms();
    });
  }

  Future<void> _checkAndTriggerAlarms() async {
    final jakarta = tz.getLocation('Asia/Jakarta');
    final nowJakarta = tz.TZDateTime.now(jakarta);

    for (final alarm in _alarms) {
      if (!alarm.isActive) continue;
      if (!alarm.days.contains(nowJakarta.weekday)) continue;

      final alarmTime = tz.TZDateTime(
        jakarta,
        nowJakarta.year,
        nowJakarta.month,
        nowJakarta.day,
        alarm.time.hour,
        alarm.time.minute,
      );

      final diff = nowJakarta.difference(alarmTime);

      if (diff.inSeconds >= 0 && diff.inMinutes < 5) {
        if (alarm.lastTriggered != null) {
          final sinceLast = nowJakarta
              .difference(tz.TZDateTime.from(alarm.lastTriggered!, jakarta));
          if (sinceLast.inMinutes < 5) continue;
        }
        await _triggerAlarmNow(alarm);
      }
    }
  }

  Future<void> _triggerAlarmNow(AlarmModel alarm) async {
    final notificationId = (alarm.id.hashCode.abs() % 2000000000) + 100000;

    await _notifications.show(
      notificationId,
      alarm.label,
      'Saatnya merawat tanamanmu!',
      _buildNotificationDetails(alarm.label),
    );

    final hasVibrator = await Vibration.hasVibrator() ?? false;
    if (hasVibrator) {
      await Vibration.vibrate(
        pattern: [0, 500, 200, 500, 200, 500],
        intensities: [0, 255, 0, 255, 0, 255],
      );
    }

    final index = _alarms.indexWhere((a) => a.id == alarm.id);
    if (index != -1) {
      _alarms[index] = alarm.copyWith(lastTriggered: DateTime.now());
      await _saveAlarms();
    }
  }

  void _onNotificationTapped(NotificationResponse response) {}

  int get activeAlarmsCount => _alarms.where((a) => a.isActive).length;

  AlarmModel? get nextAlarm {
    final active = _alarms.where((a) => a.isActive).toList();
    if (active.isEmpty) return null;
    AlarmModel? next;
    DateTime? nextTime;
    for (final alarm in active) {
      final t = alarm.getNextTriggerTime();
      if (t != null && (nextTime == null || t.isBefore(nextTime))) {
        next = alarm;
        nextTime = t;
      }
    }
    return next;
  }

  void dispose() {
    _checkTimer?.cancel();
    _alarmController.close();
  }
}
