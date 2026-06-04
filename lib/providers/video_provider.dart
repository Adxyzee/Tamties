import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class VideoModel {
  final String id;
  final String title;
  final String description;
  final String videoUrl;
  final String thumbnailUrl;
  final DateTime uploadedAt;
  final int views;

  VideoModel({
    required this.id,
    required this.title,
    required this.description,
    required this.videoUrl,
    required this.thumbnailUrl,
    required this.uploadedAt,
    this.views = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'videoUrl': videoUrl,
      'thumbnailUrl': thumbnailUrl,
      'uploadedAt': uploadedAt.toIso8601String(),
      'views': views,
    };
  }

  factory VideoModel.fromMap(Map<String, dynamic> map) {
    return VideoModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      videoUrl: map['videoUrl'] ?? '',
      thumbnailUrl: map['thumbnailUrl'] ?? '',
      uploadedAt: DateTime.tryParse(map['uploadedAt'] ?? '') ?? DateTime.now(),
      views: map['views'] ?? 0,
    );
  }
}

class VideoProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final Uuid _uuid = const Uuid();

  List<VideoModel> _videos = [];
  bool _isLoading = false;
  String? _error;

  List<VideoModel> get videos => _videos;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchVideos() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await _firestore
          .collection('videos')
          .orderBy('uploadedAt', descending: true)
          .get();

      _videos = snapshot.docs.map((doc) => VideoModel.fromMap(doc.data())).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> uploadVideo({
    required String title,
    required String description,
    required File videoFile,
    File? thumbnailFile,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final videoId = _uuid.v4();
      final videoPath = 'videos/$videoId.mp4';

      // Upload video
      final videoRef = _storage.ref().child(videoPath);
      await videoRef.putFile(videoFile);
      final videoUrl = await videoRef.getDownloadURL();

      // Upload thumbnail if provided
      String thumbnailUrl = '';
      if (thumbnailFile != null) {
        final thumbPath = 'thumbnails/$videoId.jpg';
        final thumbRef = _storage.ref().child(thumbPath);
        await thumbRef.putFile(thumbnailFile);
        thumbnailUrl = await thumbRef.getDownloadURL();
      }

      // Save to Firestore
      final video = VideoModel(
        id: videoId,
        title: title,
        description: description,
        videoUrl: videoUrl,
        thumbnailUrl: thumbnailUrl,
        uploadedAt: DateTime.now(),
      );

      await _firestore.collection('videos').doc(videoId).set(video.toMap());

      _videos.insert(0, video);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteVideo(String videoId) async {
    try {
      final video = _videos.firstWhere((v) => v.id == videoId);

      // Delete from storage
      if (video.videoUrl.isNotEmpty) {
        final videoRef = _storage.refFromURL(video.videoUrl);
        await videoRef.delete();
      }
      if (video.thumbnailUrl.isNotEmpty) {
        final thumbRef = _storage.refFromURL(video.thumbnailUrl);
        await thumbRef.delete();
      }

      // Delete from Firestore
      await _firestore.collection('videos').doc(videoId).delete();

      _videos.removeWhere((v) => v.id == videoId);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }
}
