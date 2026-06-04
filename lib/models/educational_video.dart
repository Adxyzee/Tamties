class EducationalVideo {
  final String id;
  final String title;
  final String description;
  final String youtubeUrl;
  final String thumbnailUrl;
  final Duration duration;
  final List<String> tags;
  final AccessibilityLevel accessibilityLevel;
  final DateTime createdAt;
  final bool isFavorite;
  final double playbackSpeed;
  final String uploadedBy;      // UID uploader
  final String uploaderName;    // username uploader

  const EducationalVideo({
    required this.id,
    required this.title,
    required this.description,
    required this.youtubeUrl,
    required this.thumbnailUrl,
    required this.duration,
    required this.tags,
    required this.accessibilityLevel,
    required this.createdAt,
    this.isFavorite = false,
    this.playbackSpeed = 1.0,
    this.uploadedBy = '',
    this.uploaderName = '',
  });

  factory EducationalVideo.fromFirestore(Map<String, dynamic> data) {
    return EducationalVideo(
      id: data['id'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      youtubeUrl: data['youtubeUrl'] ?? '',
      thumbnailUrl: data['thumbnailUrl'] ?? '',
      duration: Duration(seconds: data['duration'] ?? 0),
      tags: List<String>.from(data['tags'] ?? []),
      accessibilityLevel: AccessibilityLevel.values.firstWhere(
        (e) => e.toString() == data['accessibilityLevel'],
        orElse: () => AccessibilityLevel.medium,
      ),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] is DateTime
              ? data['createdAt']
              : (data['createdAt'] as dynamic).toDate())
          : DateTime.now(),
      isFavorite: data['isFavorite'] ?? false,
      playbackSpeed: (data['playbackSpeed'] ?? 1.0).toDouble(),
      uploadedBy: data['uploadedBy'] ?? '',
      uploaderName: data['uploaderName'] ?? '',
    );
  }

  factory EducationalVideo.fromJson(Map<String, dynamic> json) {
    return EducationalVideo(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      youtubeUrl: json['youtubeUrl'] ?? '',
      thumbnailUrl: json['thumbnailUrl'] ?? '',
      duration: Duration(seconds: json['duration'] ?? 0),
      tags: List<String>.from(json['tags'] ?? []),
      accessibilityLevel: AccessibilityLevel.values.firstWhere(
        (e) => e.toString() == json['accessibilityLevel'],
        orElse: () => AccessibilityLevel.medium,
      ),
      createdAt: DateTime.parse(
          json['createdAt'] ?? DateTime.now().toIso8601String()),
      isFavorite: json['isFavorite'] ?? false,
      playbackSpeed: (json['playbackSpeed'] ?? 1.0).toDouble(),
      uploadedBy: json['uploadedBy'] ?? '',
      uploaderName: json['uploaderName'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'youtubeUrl': youtubeUrl,
      'thumbnailUrl': thumbnailUrl,
      'duration': duration.inSeconds,
      'tags': tags,
      'accessibilityLevel': accessibilityLevel.toString(),
      'createdAt': createdAt.toIso8601String(),
      'isFavorite': isFavorite,
      'playbackSpeed': playbackSpeed,
      'uploadedBy': uploadedBy,
      'uploaderName': uploaderName,
    };
  }

  EducationalVideo copyWith({
    String? id,
    String? title,
    String? description,
    String? youtubeUrl,
    String? thumbnailUrl,
    Duration? duration,
    List<String>? tags,
    AccessibilityLevel? accessibilityLevel,
    DateTime? createdAt,
    bool? isFavorite,
    double? playbackSpeed,
    String? uploadedBy,
    String? uploaderName,
  }) {
    return EducationalVideo(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      duration: duration ?? this.duration,
      tags: tags ?? this.tags,
      accessibilityLevel: accessibilityLevel ?? this.accessibilityLevel,
      createdAt: createdAt ?? this.createdAt,
      isFavorite: isFavorite ?? this.isFavorite,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      uploadedBy: uploadedBy ?? this.uploadedBy,
      uploaderName: uploaderName ?? this.uploaderName,
    );
  }

  String get youtubeVideoId {
    try {
      final uri = Uri.parse(youtubeUrl);
      if (uri.host.contains('youtu.be')) {
        return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
      }
      if (uri.host.contains('youtube.com')) {
        if (uri.pathSegments.contains('embed')) {
          final idx = uri.pathSegments.indexOf('embed');
          if (idx < uri.pathSegments.length - 1) {
            return uri.pathSegments[idx + 1];
          }
        }
        return uri.queryParameters['v'] ?? '';
      }
      return '';
    } catch (_) {
      return '';
    }
  }

  bool get isAccessibleForElderly {
    return accessibilityLevel == AccessibilityLevel.high ||
        accessibilityLevel == AccessibilityLevel.medium;
  }
}

enum AccessibilityLevel { low, medium, high }

extension AccessibilityLevelExtension on AccessibilityLevel {
  String get displayName {
    switch (this) {
      case AccessibilityLevel.low: return 'Rendah';
      case AccessibilityLevel.medium: return 'Sedang';
      case AccessibilityLevel.high: return 'Tinggi';
    }
  }

  String get description {
    switch (this) {
      case AccessibilityLevel.low: return 'Konten dasar dengan sedikit fitur aksesibilitas';
      case AccessibilityLevel.medium: return 'Konten dengan fitur aksesibilitas standar';
      case AccessibilityLevel.high: return 'Konten dengan fitur aksesibilitas lengkap';
    }
  }
}
