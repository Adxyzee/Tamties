import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

class AlarmModel {
  final String id;
  final TimeOfDay time;
  final String label;
  final List<int> days; // 1=Senin ... 7=Minggu (DateTime.weekday format)
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastTriggered;

  const AlarmModel({
    required this.id,
    required this.time,
    required this.label,
    required this.days,
    required this.isActive,
    required this.createdAt,
    this.lastTriggered,
  });

  factory AlarmModel.fromJson(Map<String, dynamic> json) {
    return AlarmModel(
      id: json['id'] as String,
      time: TimeOfDay(
        hour: json['hour'] as int,
        minute: json['minute'] as int,
      ),
      label: json['label'] as String,
      days: List<int>.from(json['days'] as List),
      isActive: json['isActive'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastTriggered: json['lastTriggered'] != null
          ? DateTime.parse(json['lastTriggered'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'hour': time.hour,
      'minute': time.minute,
      'label': label,
      'days': days,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'lastTriggered': lastTriggered?.toIso8601String(),
    };
  }

  AlarmModel copyWith({
    String? id,
    TimeOfDay? time,
    String? label,
    List<int>? days,
    bool? isActive,
    DateTime? createdAt,
    DateTime? lastTriggered,
  }) {
    return AlarmModel(
      id: id ?? this.id,
      time: time ?? this.time,
      label: label ?? this.label,
      days: days ?? this.days,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      lastTriggered: lastTriggered ?? this.lastTriggered,
    );
  }

  String get formattedTime {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get dayNames {
    const names = ['', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final sorted = List<int>.from(days)..sort();
    return sorted.map((d) => names[d]).join(', ');
  }

  /// Hitung waktu trigger berikutnya dalam timezone WIB (Asia/Jakarta).
  /// Selalu berdasarkan jam perangkat yang sudah dikonversi ke WIB.
  DateTime? getNextTriggerTime() {
    if (!isActive || days.isEmpty) return null;

    final jakarta = tz.getLocation('Asia/Jakarta');
    final nowJkt = tz.TZDateTime.now(jakarta);
    final todayWeekday = nowJkt.weekday; // 1=Senin, 7=Minggu

    for (int i = 0; i <= 7; i++) {
      int checkWeekday = todayWeekday + i;
      if (checkWeekday > 7) checkWeekday -= 7;

      if (days.contains(checkWeekday)) {
        // Buat TZDateTime di Jakarta untuk hari dan jam alarm
        final candidate = tz.TZDateTime(
          jakarta,
          nowJkt.year,
          nowJkt.month,
          nowJkt.day + i,
          time.hour,
          time.minute,
        );

        // Kalau hari ini tapi sudah lewat, skip ke iterasi berikutnya
        if (i == 0 && candidate.isBefore(nowJkt)) continue;

        // Kembalikan sebagai DateTime biasa (UTC di-convert ke lokal WIB)
        return candidate.toLocal();
      }
    }
    return null;
  }

  @override
  String toString() =>
      'AlarmModel(id: $id, time: $formattedTime, label: $label, days: $dayNames, active: $isActive)';
}
