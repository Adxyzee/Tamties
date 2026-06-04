import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  user,
  admin,
}

class AppUser {
  final String id;
  final String username;
  final String name;      // ← field nama lengkap / display name
  final String email;
  final String? profileImageUrl;
  final DateTime createdAt;
  final DateTime lastLoginAt;
  final List<String> favoriteVideos;
  final AccessibilityLevel accessibilityLevel;
  final bool voiceEnabled;
  final double playbackSpeed;
  final bool isElderlyMode;
  final bool isChildMode;
  final UserRole role;

  const AppUser({
    required this.id,
    required this.username,
    String? name,
    required this.email,
    this.profileImageUrl,
    required this.createdAt,
    required this.lastLoginAt,
    this.favoriteVideos = const [],
    this.accessibilityLevel = AccessibilityLevel.medium,
    this.voiceEnabled = true,
    this.playbackSpeed = 1.0,
    this.isElderlyMode = false,
    this.isChildMode = false,
    this.role = UserRole.user,
  }) : name = name ?? username; // fallback ke username kalau name kosong

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final username = data['username'] ?? '';
    final name = (data['name'] as String?)?.isNotEmpty == true
        ? data['name'] as String
        : username;
    return AppUser(
      id: doc.id,
      username: username,
      name: name,
      email: data['email'] ?? '$username@tamties.app',
      profileImageUrl: data['profileImageUrl'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      lastLoginAt: data['lastLoginAt'] != null
          ? (data['lastLoginAt'] as Timestamp).toDate()
          : DateTime.now(),
      favoriteVideos: List<String>.from(data['favoriteVideos'] ?? []),
      accessibilityLevel: AccessibilityLevel.values.firstWhere(
        (e) => e.toString() == data['accessibilityLevel'],
        orElse: () => AccessibilityLevel.medium,
      ),
      voiceEnabled: data['voiceEnabled'] ?? true,
      playbackSpeed: (data['playbackSpeed'] ?? 1.0).toDouble(),
      isElderlyMode: data['isElderlyMode'] ?? false,
      isChildMode: data['isChildMode'] ?? false,
      role: UserRole.values.firstWhere(
        (e) => e.toString() == data['role'],
        orElse: () => UserRole.user,
      ),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'username': username,
      'name': name,
      'email': email,
      'profileImageUrl': profileImageUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastLoginAt': Timestamp.fromDate(lastLoginAt),
      'favoriteVideos': favoriteVideos,
      'accessibilityLevel': accessibilityLevel.toString(),
      'voiceEnabled': voiceEnabled,
      'playbackSpeed': playbackSpeed,
      'isElderlyMode': isElderlyMode,
      'isChildMode': isChildMode,
      'role': role.toString(),
    };
  }

  AppUser copyWith({
    String? id,
    String? username,
    String? name,
    String? email,
    String? profileImageUrl,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    List<String>? favoriteVideos,
    AccessibilityLevel? accessibilityLevel,
    bool? voiceEnabled,
    double? playbackSpeed,
    bool? isElderlyMode,
    bool? isChildMode,
    UserRole? role,
  }) {
    return AppUser(
      id: id ?? this.id,
      username: username ?? this.username,
      name: name ?? this.name,
      email: email ?? this.email,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      favoriteVideos: favoriteVideos ?? this.favoriteVideos,
      accessibilityLevel: accessibilityLevel ?? this.accessibilityLevel,
      voiceEnabled: voiceEnabled ?? this.voiceEnabled,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      isElderlyMode: isElderlyMode ?? this.isElderlyMode,
      isChildMode: isChildMode ?? this.isChildMode,
      role: role ?? this.role,
    );
  }

  bool get hasAccessibilityNeeds =>
      isElderlyMode || accessibilityLevel == AccessibilityLevel.high;

  bool get needsSimplifiedUI => isChildMode || isElderlyMode;

  bool get isAdmin => role == UserRole.admin;

  @override
  String toString() =>
      'AppUser(id: $id, username: $username, name: $name, role: $role)';
}

enum AccessibilityLevel {
  low,
  medium,
  high;

  String get displayName {
    switch (this) {
      case AccessibilityLevel.low:
        return 'Rendah';
      case AccessibilityLevel.medium:
        return 'Sedang';
      case AccessibilityLevel.high:
        return 'Tinggi';
    }
  }

  String get description {
    switch (this) {
      case AccessibilityLevel.low:
        return 'Aksesibilitas dasar';
      case AccessibilityLevel.medium:
        return 'Aksesibilitas sedang';
      case AccessibilityLevel.high:
        return 'Aksesibilitas penuh';
    }
  }
}
