class AchievementProgress {
  final int totalPoints;
  final int streakDays;
  final int plantsScanned;
  final int alarmsCompleted;
  final List<String> badges;

  AchievementProgress({
    required this.totalPoints,
    required this.streakDays,
    required this.plantsScanned,
    required this.alarmsCompleted,
    required this.badges,
  });

  factory AchievementProgress.fromMap(Map<String, dynamic> data) {
    return AchievementProgress(
      totalPoints: data['totalPoints'] ?? 0,
      streakDays: data['streakDays'] ?? 0,
      plantsScanned: data['plantsScanned'] ?? 0,
      alarmsCompleted: data['alarmsCompleted'] ?? 0,
      badges: List<String>.from(data['badges'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'totalPoints': totalPoints,
      'streakDays': streakDays,
      'plantsScanned': plantsScanned,
      'alarmsCompleted': alarmsCompleted,
      'badges': badges,
    };
  }
}
