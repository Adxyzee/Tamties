import 'package:cloud_firestore/cloud_firestore.dart';

enum PlantStage {
  seed('Bibit', 0),
  sprout('Tunas', 1),
  growing('Tumbuh', 2),
  mature('Dewasa', 3),
  flowering('Berbunga', 4),
  fruiting('Berbuah', 5),
  harvest('Siapan Panen', 6);

  const PlantStage(this.displayName, this.level);
  final String displayName;
  final int level;

  static PlantStage fromLevel(int level) {
    return PlantStage.values.firstWhere(
      (stage) => stage.level == level,
      orElse: () => PlantStage.seed,
    );
  }
}

class PlantProgress {
  final String id;
  final String userId;
  final int plantNumber; // 1, 2, atau 3
  final PlantStage currentStage;
  final int dailyWaterCount; // Jumlah siram hari ini
  final int totalWaterCount; // Total siram keseluruhan
  final DateTime lastWaterDate;
  final DateTime createdAt;
  final DateTime? harvestedAt;
  final bool isCompleted;
  final int coinsEarned;

  const PlantProgress({
    required this.id,
    required this.userId,
    required this.plantNumber,
    required this.currentStage,
    required this.dailyWaterCount,
    required this.totalWaterCount,
    required this.lastWaterDate,
    required this.createdAt,
    this.harvestedAt,
    required this.isCompleted,
    required this.coinsEarned,
  });

  factory PlantProgress.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PlantProgress(
      id: doc.id,
      userId: data['userId'] ?? '',
      plantNumber: data['plantNumber'] ?? 1,
      currentStage: PlantStage.fromLevel(data['currentStage'] ?? 0),
      dailyWaterCount: data['dailyWaterCount'] ?? 0,
      totalWaterCount: data['totalWaterCount'] ?? 0,
      lastWaterDate: (data['lastWaterDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      harvestedAt: (data['harvestedAt'] as Timestamp?)?.toDate(),
      isCompleted: data['isCompleted'] ?? false,
      coinsEarned: data['coinsEarned'] ?? 0,
    );
  }

  factory PlantProgress.fromJson(Map<String, dynamic> json) {
    return PlantProgress(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      plantNumber: json['plantNumber'] ?? 1,
      currentStage: PlantStage.fromLevel(json['currentStage'] ?? 0),
      dailyWaterCount: json['dailyWaterCount'] ?? 0,
      totalWaterCount: json['totalWaterCount'] ?? 0,
      lastWaterDate: DateTime.parse(json['lastWaterDate'] ?? DateTime.now().toIso8601String()),
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      harvestedAt: json['harvestedAt'] != null ? DateTime.parse(json['harvestedAt']) : null,
      isCompleted: json['isCompleted'] ?? false,
      coinsEarned: json['coinsEarned'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'plantNumber': plantNumber,
      'currentStage': currentStage.level,
      'dailyWaterCount': dailyWaterCount,
      'totalWaterCount': totalWaterCount,
      'lastWaterDate': Timestamp.fromDate(lastWaterDate),
      'createdAt': Timestamp.fromDate(createdAt),
      'harvestedAt': harvestedAt != null ? Timestamp.fromDate(harvestedAt!) : null,
      'isCompleted': isCompleted,
      'coinsEarned': coinsEarned,
    };
  }

  PlantProgress copyWith({
    String? id,
    String? userId,
    int? plantNumber,
    PlantStage? currentStage,
    int? dailyWaterCount,
    int? totalWaterCount,
    DateTime? lastWaterDate,
    DateTime? createdAt,
    DateTime? harvestedAt,
    bool? isCompleted,
    int? coinsEarned,
  }) {
    return PlantProgress(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      plantNumber: plantNumber ?? this.plantNumber,
      currentStage: currentStage ?? this.currentStage,
      dailyWaterCount: dailyWaterCount ?? this.dailyWaterCount,
      totalWaterCount: totalWaterCount ?? this.totalWaterCount,
      lastWaterDate: lastWaterDate ?? this.lastWaterDate,
      createdAt: createdAt ?? this.createdAt,
      harvestedAt: harvestedAt ?? this.harvestedAt,
      isCompleted: isCompleted ?? this.isCompleted,
      coinsEarned: coinsEarned ?? this.coinsEarned,
    );
  }

  // Cek apakah hari ini sudah siram
  bool get wateredToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastWaterDay = DateTime(lastWaterDate.year, lastWaterDate.month, lastWaterDate.day);
    return today.isAtSameMomentAs(lastWaterDay);
  }

  // Cek apakah bisa siram (belum 1x hari ini)
  bool get canWater {
    return !wateredToday || dailyWaterCount < 1;
  }

  // Cek apakah siap naik ke stage berikutnya
  bool get readyToAdvance {
    return dailyWaterCount >= 1 && currentStage.level < PlantStage.harvest.level;
  }

  // Dapatkan stage berikutnya
  PlantStage? get nextStage {
    if (currentStage.level >= PlantStage.harvest.level) return null;
    return PlantStage.fromLevel(currentStage.level + 1);
  }

  // Jumlah maksimal siram untuk stage ini
  int get maxDailyWater {
    return 1;
  }

  // Progress percentage
  double get progressPercentage {
    return dailyWaterCount / maxDailyWater;
  }

  // Total stage untuk tanaman ini
  int get totalStages {
    return PlantStage.harvest.level + 1;
  }
}
