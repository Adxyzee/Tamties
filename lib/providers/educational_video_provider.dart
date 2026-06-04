import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../models/educational_video.dart';
import '../models/video_playlist.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';

class EducationalVideoProvider with ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();

  List<EducationalVideo> _videos = [];
  List<EducationalVideo> _myVideos = [];
  final List<VideoPlaylist> _playlists = [];
  final List<EducationalVideo> _favoriteVideos = [];
  EducationalVideo? _currentVideo;
  YoutubePlayerController? _youtubeController;
  bool _isLoading = false;
  bool _isMyVideosLoading = false;
  String? _error;
  AccessibilityLevel _selectedAccessibilityLevel = AccessibilityLevel.medium;
  double _playbackSpeed = 1.0;
  bool _autoPlay = true;
  bool _subtitlesEnabled = true;

  String? get _userId => _authService.currentUser?.id;
  String? get _userName => _authService.currentUser?.name;

  // Getters
  List<EducationalVideo> get videos => _videos;
  List<EducationalVideo> get myVideos => _myVideos;
  List<VideoPlaylist> get playlists => _playlists;
  List<EducationalVideo> get favoriteVideos => _favoriteVideos;
  EducationalVideo? get currentVideo => _currentVideo;
  YoutubePlayerController? get youtubeController => _youtubeController;
  bool get isLoading => _isLoading;
  bool get isMyVideosLoading => _isMyVideosLoading;
  String? get error => _error;
  AccessibilityLevel get selectedAccessibilityLevel => _selectedAccessibilityLevel;
  double get playbackSpeed => _playbackSpeed;
  bool get autoPlay => _autoPlay;
  bool get subtitlesEnabled => _subtitlesEnabled;

  List<EducationalVideo> get filteredVideos {
    return _videos.where((video) {
      return video.accessibilityLevel.index >= _selectedAccessibilityLevel.index;
    }).toList();
  }

  // ── LOAD ALL VIDEOS ─────────────────────────────────────────────────────
  Future<void> loadVideos() async {
    _setLoading(true);
    try {
      await _loadPreferences();
      await _firebaseService.seedVideosData();

      final videosData = await _firebaseService.getVideos();
      final favoriteIds = _userId != null
          ? await _firebaseService.getFavoriteVideoIds(_userId!)
          : <String>[];

      _videos = videosData.map((data) {
        data['isFavorite'] = favoriteIds.contains(data['id']);
        return EducationalVideo.fromFirestore(data);
      }).toList();

      _error = null;
    } catch (e) {
      _error = 'Gagal memuat video: $e';
    } finally {
      _setLoading(false);
    }
  }

  // ── LOAD VIDEO MILIK USER (MY CHANNEL) ─────────────────────────────────
  Future<void> loadMyVideos() async {
    if (_userId == null) return;
    _isMyVideosLoading = true;
    notifyListeners();

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('educational_videos')
          .where('uploadedBy', isEqualTo: _userId)
          .orderBy('createdAt', descending: true)
          .get();

      _myVideos = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return EducationalVideo.fromFirestore(data);
      }).toList();

      _error = null;
    } catch (e) {
      _error = 'Gagal memuat video channel: $e';
    } finally {
      _isMyVideosLoading = false;
      notifyListeners();
    }
  }

  // ── TAMBAH VIDEO (USER / ADMIN) ─────────────────────────────────────────
  Future<void> addVideoFromUrl(
    String youtubeUrl, {
    required String title,
    required String description,
    required List<String> tags,
    AccessibilityLevel accessibilityLevel = AccessibilityLevel.medium,
    bool toMyChannel = false, // true = simpan ke channel user
  }) async {
    _setLoading(true);
    try {
      final videoId = YoutubePlayer.convertUrlToId(youtubeUrl);
      if (videoId == null) {
        throw Exception('URL YouTube tidak valid');
      }

      final thumbnailUrl = 'https://img.youtube.com/vi/$videoId/mqdefault.jpg';

      await _firebaseService.addVideo({
        'title': title,
        'description': description,
        'youtubeUrl': youtubeUrl,
        'thumbnailUrl': thumbnailUrl,
        'duration': 300,
        'tags': tags,
        'accessibilityLevel': accessibilityLevel.toString(),
        'createdAt': FieldValue.serverTimestamp(),
        'uploadedBy': _userId ?? '',
        'uploaderName': _userName ?? '',
      });

      // Reload list yang sesuai
      if (toMyChannel) {
        await loadMyVideos();
      } else {
        await loadVideos();
      }
      _error = null;
    } catch (e) {
      _error = 'Gagal menambah video: $e';
      _setLoading(false);
      notifyListeners();
    }
  }

  // ── HAPUS VIDEO ─────────────────────────────────────────────────────────
  Future<void> deleteVideo(String videoId, {bool fromMyChannel = false}) async {
    try {
      await _firebaseService.deleteVideo(videoId);
      _videos.removeWhere((v) => v.id == videoId);
      _myVideos.removeWhere((v) => v.id == videoId);
      notifyListeners();
    } catch (e) {
      _error = 'Gagal menghapus video: $e';
      notifyListeners();
    }
  }

  // ── FAVORIT ─────────────────────────────────────────────────────────────
  void toggleFavorite(EducationalVideo video) async {
    if (_userId == null) {
      _error = 'Harus login untuk menambah favorit';
      notifyListeners();
      return;
    }

    final newIsFavorite = !video.isFavorite;
    final updatedVideo = video.copyWith(isFavorite: newIsFavorite);
    final index = _videos.indexWhere((v) => v.id == video.id);

    if (index != -1) {
      _videos[index] = updatedVideo;
      if (newIsFavorite) {
        if (!_favoriteVideos.any((v) => v.id == video.id)) {
          _favoriteVideos.add(updatedVideo);
        }
      } else {
        _favoriteVideos.removeWhere((v) => v.id == video.id);
      }
      notifyListeners();
    }

    try {
      await _firebaseService.toggleFavoriteVideo(_userId!, video.id, newIsFavorite);
    } catch (e) {
      if (index != -1) _videos[index] = video;
      if (newIsFavorite) {
        _favoriteVideos.removeWhere((v) => v.id == video.id);
      } else {
        if (!_favoriteVideos.any((v) => v.id == video.id)) {
          _favoriteVideos.add(video);
        }
      }
      _error = 'Gagal update favorit: $e';
      notifyListeners();
    }
  }

  // ── PLAY VIDEO ──────────────────────────────────────────────────────────
  Future<void> playVideo(EducationalVideo video) async {
    _currentVideo = video;
    final videoId = video.youtubeVideoId;
    if (videoId.isEmpty) {
      _error = 'Video ID tidak valid';
      notifyListeners();
      return;
    }
    if (_youtubeController != null) {
      try {
        _youtubeController!.pause();
        _youtubeController!.seekTo(Duration.zero);
      } catch (_) {}
      _youtubeController!.dispose();
      _youtubeController = null;
    }
    await Future.delayed(const Duration(milliseconds: 100));
    _youtubeController = YoutubePlayerController(
      initialVideoId: videoId,
      flags: YoutubePlayerFlags(
        autoPlay: _autoPlay,
        mute: false,
        enableCaption: _subtitlesEnabled,
        captionLanguage: 'id',
        forceHD: false,
        loop: false,
      ),
    );
    _youtubeController!.addListener(_onControllerReady);
    notifyListeners();
  }

  void _onControllerReady() {
    if (_youtubeController!.value.isReady) {
      _youtubeController!.setPlaybackRate(_playbackSpeed);
      _youtubeController!.removeListener(_onControllerReady);
    }
  }

  void setAccessibilityLevel(AccessibilityLevel level) {
    _selectedAccessibilityLevel = level;
    _savePreferences();
    notifyListeners();
  }

  void setPlaybackSpeed(double speed) {
    _playbackSpeed = speed;
    _youtubeController?.setPlaybackRate(speed);
    _savePreferences();
    notifyListeners();
  }

  void setAutoPlay(bool autoPlay) {
    _autoPlay = autoPlay;
    _savePreferences();
    notifyListeners();
  }

  void setSubtitlesEnabled(bool enabled) {
    _subtitlesEnabled = enabled;
    _savePreferences();
    notifyListeners();
  }

  Future<void> _savePreferences() async {
    if (_userId == null) return;
    await _firebaseService.saveUserPreferences(_userId!, {
      'accessibilityLevel': _selectedAccessibilityLevel.toString(),
      'playbackSpeed': _playbackSpeed,
      'autoPlay': _autoPlay,
      'subtitlesEnabled': _subtitlesEnabled,
    });
  }

  Future<void> _loadPreferences() async {
    if (_userId == null) {
      _selectedAccessibilityLevel = AccessibilityLevel.medium;
      _playbackSpeed = 1.0;
      _autoPlay = true;
      _subtitlesEnabled = true;
      notifyListeners();
      return;
    }
    try {
      final prefs = await _firebaseService.getUserPreferences(_userId!);
      _selectedAccessibilityLevel = AccessibilityLevel.values.firstWhere(
        (e) => e.toString() == prefs['accessibilityLevel'],
        orElse: () => AccessibilityLevel.medium,
      );
      _playbackSpeed = (prefs['playbackSpeed'] ?? 1.0).toDouble();
      _autoPlay = prefs['autoPlay'] ?? true;
      _subtitlesEnabled = prefs['subtitlesEnabled'] ?? true;
    } catch (e) {
      debugPrint('Error loading preferences: $e');
      _selectedAccessibilityLevel = AccessibilityLevel.medium;
      _playbackSpeed = 1.0;
      _autoPlay = true;
      _subtitlesEnabled = true;
    }
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void cleanupController() {
    if (_youtubeController != null) {
      try {
        _youtubeController!.removeListener(_onControllerReady);
        _youtubeController!.pause();
        _youtubeController!.seekTo(Duration.zero);
        _youtubeController!.dispose();
      } catch (_) {}
      _youtubeController = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    if (_youtubeController != null) {
      try {
        _youtubeController!.pause();
        _youtubeController!.seekTo(Duration.zero);
        _youtubeController!.dispose();
      } catch (_) {}
      _youtubeController = null;
    }
    super.dispose();
  }
}
