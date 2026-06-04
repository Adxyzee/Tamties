import 'educational_video.dart';

class VideoPlaylist {
  final String id;
  final String name;
  final String description;
  final List<String> videoIds;
  final String coverImageUrl;
  final AccessibilityLevel accessibilityLevel;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPublic;
  final int totalDuration;

  const VideoPlaylist({
    required this.id,
    required this.name,
    required this.description,
    required this.videoIds,
    required this.coverImageUrl,
    required this.accessibilityLevel,
    required this.createdAt,
    required this.updatedAt,
    this.isPublic = false,
    required this.totalDuration,
  });

  factory VideoPlaylist.fromJson(Map<String, dynamic> json) {
    return VideoPlaylist(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      videoIds: List<String>.from(json['videoIds'] ?? []),
      coverImageUrl: json['coverImageUrl'] ?? '',
      accessibilityLevel: AccessibilityLevel.values.firstWhere(
        (e) => e.toString() == json['accessibilityLevel'],
        orElse: () => AccessibilityLevel.medium,
      ),
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updatedAt'] ?? DateTime.now().toIso8601String()),
      isPublic: json['isPublic'] ?? false,
      totalDuration: json['totalDuration'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'videoIds': videoIds,
      'coverImageUrl': coverImageUrl,
      'accessibilityLevel': accessibilityLevel.toString(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isPublic': isPublic,
      'totalDuration': totalDuration,
    };
  }

  VideoPlaylist copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? videoIds,
    String? coverImageUrl,
    AccessibilityLevel? accessibilityLevel,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPublic,
    int? totalDuration,
  }) {
    return VideoPlaylist(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      videoIds: videoIds ?? this.videoIds,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      accessibilityLevel: accessibilityLevel ?? this.accessibilityLevel,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPublic: isPublic ?? this.isPublic,
      totalDuration: totalDuration ?? this.totalDuration,
    );
  }

  String get formattedDuration {
    final hours = totalDuration ~/ 3600;
    final minutes = (totalDuration % 3600) ~/ 60;
    
    if (hours > 0) {
      return '${hours}j ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }

  int get videoCount => videoIds.length;
}

enum PlaylistType {
  educational,
  entertainment,
  skill,
  story,
  music,
}

extension PlaylistTypeExtension on PlaylistType {
  String get displayName {
    switch (this) {
      case PlaylistType.educational:
        return 'Edukasi';
      case PlaylistType.entertainment:
        return 'Hiburan';
      case PlaylistType.skill:
        return 'Keterampilan';
      case PlaylistType.story:
        return 'Cerita';
      case PlaylistType.music:
        return 'Musik';
    }
  }

  String get iconEmoji {
    switch (this) {
      case PlaylistType.educational:
        return '📚';
      case PlaylistType.entertainment:
        return '🎮';
      case PlaylistType.skill:
        return '🛠️';
      case PlaylistType.story:
        return '📖';
      case PlaylistType.music:
        return '🎵';
    }
  }
}
