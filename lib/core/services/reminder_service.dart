import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import '../database/planner_repository.dart';

class ReminderService {
  ReminderService._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void>? _initializing;

  static Future<void> _initialize() => _initializing ??= _initializePlugin();

  static Future<void> _initializePlugin() async {
    timezone_data.initializeTimeZones();
    final localZone = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(localZone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        linux: LinuxInitializationSettings(defaultActionName: 'Open planner'),
        windows: WindowsInitializationSettings(
          appName: 'Smart Student Planner',
          appUserModelId: 'com.example.smart_student_planner_app',
          guid: '2D6D8B74-77E1-4DCE-9C18-0E6D3048A0B1',
          groupName: 'Smart Student Planner',
        ),
      ),
    );
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'planner_reminders',
      'Planner reminders',
      channelDescription: 'Task, assignment, exam and study reminders',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
    macOS: DarwinNotificationDetails(),
    linux: LinuxNotificationDetails(defaultActionName: 'Open planner'),
    windows: WindowsNotificationDetails(),
  );

  static Future<bool> requestPermission() async {
    await _initialize();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    return true;
  }

  static int notificationId(int userId, int recordId, String table) {
    final type = switch (table) {
      'tasks' => 1,
      'assignments' => 2,
      'exams' => 3,
      'study_sessions' => 4,
      _ => throw ArgumentError.value(
        table,
        'table',
        'Unsupported reminder type',
      ),
    };
    return (((userId & 0x7fff) * 100000) + recordId * 10 + type) & 0x7fffffff;
  }

  static Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    if (!at.isAfter(DateTime.now())) {
      throw ArgumentError.value(
        at,
        'at',
        'Reminder time must be in the future.',
      );
    }
    final permitted = await requestPermission();
    if (!permitted) {
      throw StateError('Notification permission was not granted.');
    }
    await _plugin.cancel(id: id);
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: timezone.TZDateTime.from(at, timezone.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  static Future<void> scheduleWeekly({
    required int id,
    required String title,
    required int weekday,
    required String startTime,
    required String location,
  }) async {
    final permitted = await requestPermission();
    if (!permitted) {
      throw StateError('Notification permission was not granted.');
    }
    final parts = startTime.split(':');
    final hour = int.tryParse(parts.first) ?? 9;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final now = DateTime.now();
    var days = (weekday - now.weekday) % 7;
    var first = DateTime(now.year, now.month, now.day + days, hour, minute);
    if (!first.isAfter(now)) first = first.add(const Duration(days: 7));
    await _plugin.cancel(id: id);
    await _plugin.zonedSchedule(
      id: id,
      title: 'Study session: $title',
      body: location.isEmpty
          ? 'Your study session is starting.'
          : 'Study session at $location.',
      scheduledDate: timezone.TZDateTime.from(first, timezone.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  static Future<void> cancel(int id) async {
    await _initialize();
    await _plugin.cancel(id: id);
  }

  static Future<void> cancelAll() async {
    await _initialize();
    await _plugin.cancelAll();
  }

  static Future<void> syncUser(int userId, {required bool enabled}) async {
    const tables = ['tasks', 'assignments', 'exams', 'study_sessions'];
    final recordsByTable = <String, List<Map<String, Object?>>>{};
    var hasReminder = false;
    for (final table in tables) {
      final records = await PlannerRepository.instance.list(table, userId);
      recordsByTable[table] = records;
      hasReminder |= records.any((record) {
        if (table == 'study_sessions') return record['reminder_enabled'] == 1;
        final reminder = DateTime.tryParse('${record['reminder_at']}');
        return reminder != null && reminder.isAfter(DateTime.now());
      });
    }
    if (enabled && hasReminder && !await requestPermission()) {
      throw StateError('Notification permission was not granted.');
    }
    for (final table in tables) {
      final records = recordsByTable[table]!;
      for (final record in records) {
        final id = notificationId(userId, record['id']! as int, table);
        if (!enabled) {
          await cancel(id);
          continue;
        }
        if (table == 'study_sessions') {
          if (record['reminder_enabled'] == 1) {
            await scheduleWeekly(
              id: id,
              title: '${record['title']}',
              weekday: record['weekday']! as int,
              startTime: '${record['start_time']}',
              location: '${record['location'] ?? ''}',
            );
          } else {
            await cancel(id);
          }
          continue;
        }
        final reminder = DateTime.tryParse('${record['reminder_at']}');
        if (reminder != null && reminder.isAfter(DateTime.now())) {
          await schedule(
            id: id,
            title: '${record['title']}',
            body:
                'Your ${table == 'exams'
                    ? 'exam'
                    : table == 'assignments'
                    ? 'assignment'
                    : 'task'} reminder is due.',
            at: reminder,
          );
        } else {
          await cancel(id);
        }
      }
    }
  }
}
