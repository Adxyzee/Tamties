import 'package:cloud_firestore/cloud_firestore.dart';

class ScanQuota {
  final String userId;
  final int totalQuota;       // total kuota scan yang diberikan admin
  final int usedQuota;        // sudah berapa kali dipakai
  final bool scanEnabled;     // apakah fitur scan aktif untuk user ini
  final DateTime? lastReset;  // kapan terakhir direset
  final DateTime createdAt;
  final DateTime updatedAt;

  const ScanQuota({
    required this.userId,
    this.totalQuota = 0,
    this.usedQuota = 0,
    this.scanEnabled = false,
    this.lastReset,
    required this.createdAt,
    required this.updatedAt,
  });

  int get remainingQuota => totalQuota - usedQuota;
  bool get canScan => scanEnabled && remainingQuota > 0;
  double get usagePercent => totalQuota > 0 ? usedQuota / totalQuota : 0;

  factory ScanQuota.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ScanQuota(
      userId: doc.id,
      totalQuota: data['totalQuota'] ?? 0,
      usedQuota: data['usedQuota'] ?? 0,
      scanEnabled: data['scanEnabled'] ?? false,
      lastReset: data['lastReset'] != null
          ? (data['lastReset'] as Timestamp).toDate()
          : null,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'totalQuota': totalQuota,
      'usedQuota': usedQuota,
      'scanEnabled': scanEnabled,
      'lastReset': lastReset != null ? Timestamp.fromDate(lastReset!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  ScanQuota copyWith({
    int? totalQuota,
    int? usedQuota,
    bool? scanEnabled,
    DateTime? lastReset,
    DateTime? updatedAt,
  }) {
    return ScanQuota(
      userId: userId,
      totalQuota: totalQuota ?? this.totalQuota,
      usedQuota: usedQuota ?? this.usedQuota,
      scanEnabled: scanEnabled ?? this.scanEnabled,
      lastReset: lastReset ?? this.lastReset,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ApiUsage {
  final String service;       // 'plantnet', 'gemini', 'perenual'
  final int dailyLimit;
  final int usedToday;
  final DateTime date;        // tanggal tracking
  final DateTime updatedAt;

  const ApiUsage({
    required this.service,
    required this.dailyLimit,
    this.usedToday = 0,
    required this.date,
    required this.updatedAt,
  });

  int get remaining => dailyLimit - usedToday;
  double get usagePercent => dailyLimit > 0 ? usedToday / dailyLimit : 0;

  factory ApiUsage.fromMap(Map<String, dynamic> map) {
    return ApiUsage(
      service: map['service'] ?? '',
      dailyLimit: map['dailyLimit'] ?? 0,
      usedToday: map['usedToday'] ?? 0,
      date: (map['date'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'service': service,
      'dailyLimit': dailyLimit,
      'usedToday': usedToday,
      'date': Timestamp.fromDate(date),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
