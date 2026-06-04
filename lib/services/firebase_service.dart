import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/plant.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── VIDEO EDUKASI ────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getVideos() async {
    final snapshot = await _firestore
        .collection('educational_videos')
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList();
  }

  Future<void> addVideo(Map<String, dynamic> videoData) async {
    await _firestore.collection('educational_videos').add(videoData);
  }

  Future<void> deleteVideo(String videoId) async {
    await _firestore.collection('educational_videos').doc(videoId).delete();
  }

  Future<void> seedVideosData() async {
    final videosCollection = _firestore.collection('educational_videos');
    final existing = await videosCollection.limit(1).get();
    if (existing.docs.isNotEmpty) return;

    final List<Map<String, dynamic>> mockVideos = [
      {
        'title': 'Cara Mudah Menanam Tanaman Hias untuk Pemula',
        'description': 'Panduan lengkap menanam dan merawat tanaman hias di rumah dengan langkah-langkah yang mudah diikuti.',
        'youtubeUrl': 'https://www.youtube.com/watch?v=IOmK69kX9hE',
        'thumbnailUrl': 'https://img.youtube.com/vi/IOmK69kX9hE/mqdefault.jpg',
        'duration': 480,
        'tags': ['tanaman hias', 'berkebun', 'pemula'],
        'accessibilityLevel': 'AccessibilityLevel.medium',
        'createdAt': FieldValue.serverTimestamp(),
      },
      {
        'title': '7 Tanaman Obat yang Wajib Ditanam di Rumah',
        'description': 'Mengenal berbagai tanaman obat tradisional Indonesia dan manfaatnya untuk kesehatan keluarga.',
        'youtubeUrl': 'https://www.youtube.com/watch?v=3jKlZbYqEhQ',
        'thumbnailUrl': 'https://img.youtube.com/vi/3jKlZbYqEhQ/mqdefault.jpg',
        'duration': 600,
        'tags': ['tanaman obat', 'kesehatan', 'herbal'],
        'accessibilityLevel': 'AccessibilityLevel.medium',
        'createdAt': FieldValue.serverTimestamp(),
      },
      {
        'title': 'Tips Berkebun Sayur di Lahan Sempit',
        'description': 'Cara praktis bercocok tanam sayuran organik di pekarangan rumah yang terbatas.',
        'youtubeUrl': 'https://www.youtube.com/watch?v=R4mFzJkKdxc',
        'thumbnailUrl': 'https://img.youtube.com/vi/R4mFzJkKdxc/mqdefault.jpg',
        'duration': 540,
        'tags': ['berkebun', 'sayuran', 'lahan sempit'],
        'accessibilityLevel': 'AccessibilityLevel.high',
        'createdAt': FieldValue.serverTimestamp(),
      },
    ];

    for (var video in mockVideos) {
      await videosCollection.add(video);
    }
  }

  // ── USER PREFERENCES & FAVORITES ────────────────────────────────────────
  Future<Map<String, dynamic>> getUserPreferences(String userId) async {
    final doc = await _firestore.collection('user_preferences').doc(userId).get();
    if (doc.exists) {
      return doc.data() as Map<String, dynamic>;
    }
    // Default preferences
    return {
      'accessibilityLevel': 'AccessibilityLevel.medium',
      'playbackSpeed': 1.0,
      'autoPlay': true,
      'subtitlesEnabled': true,
      'favoriteVideoIds': [],
    };
  }

  Future<void> saveUserPreferences(String userId, Map<String, dynamic> preferences) async {
    await _firestore.collection('user_preferences').doc(userId).set(preferences, SetOptions(merge: true));
  }

  Future<List<String>> getFavoriteVideoIds(String userId) async {
    final prefs = await getUserPreferences(userId);
    final ids = prefs['favoriteVideoIds'] as List<dynamic>?;
    return ids?.map((e) => e.toString()).toList() ?? [];
  }

  Future<void> toggleFavoriteVideo(String userId, String videoId, bool isFavorite) async {
    final prefs = await getUserPreferences(userId);
    List<String> favoriteIds = prefs['favoriteVideoIds']?.map((e) => e.toString()).toList() ?? [];

    if (isFavorite) {
      if (!favoriteIds.contains(videoId)) {
        favoriteIds.add(videoId);
      }
    } else {
      favoriteIds.remove(videoId);
    }

    prefs['favoriteVideoIds'] = favoriteIds;
    await saveUserPreferences(userId, prefs);
  }

  // Seed Data Tanaman Indonesia
  Future<void> seedPlantsData() async {
    final plantsCollection = _firestore.collection('plants');

    final List<Map<String, dynamic>> mockPlants = [
      {
        'name': 'Lidah Buaya',
        'scientificName': 'Aloe Vera',
        'description': 'Tanaman sukulen yang kaya manfaat.',
        'careInstructions': 'Siram saat tanah kering. Simpan di tempat yang cukup cahaya mataharinya.',
        'benefits': ['Menyembuhkan luka', 'Perawatan rambut', 'Melembapkan kulit'],
        'waterFrequency': 'Setiap 2-3 minggu',
        'sunlightRequirement': 'Cahaya tidak langsung yang terang',
        'voicePrompt': 'Lidah Buaya, nama ilmiah Aloe Vera. Tanaman ini berguna untuk menyembuhkan luka dan melembapkan kulit. Perlu disiram setiap dua minggu.',
        'imageUrl': 'https://firebasestorage.googleapis.com/v0/b/mock/aloe_vera.jpg',
      },
      {
        'name': 'Kumis Kucing',
        'scientificName': 'Orthosiphon aristatus',
        'description': 'Tanaman obat dengan bunga menyerupai kumis kucing.',
        'careInstructions': 'Beri pupuk kandang secara rutin. Pastikan drainase tanah baik.',
        'benefits': ['Melancarkan saluran kemih', 'Mengobati asam urat', 'Menurunkan tekanan darah'],
        'waterFrequency': 'Setiap 2-3 hari',
        'sunlightRequirement': 'Cahaya matahari penuh atau parsial',
        'voicePrompt': 'Kumis Kucing. Tanaman obat ini terkenal dapat melancarkan saluran kemih dan mengobati asam urat.',
        'imageUrl': 'https://firebasestorage.googleapis.com/v0/b/mock/kumis_kucing.jpg',
      },
      {
        'name': 'Sirih Gading',
        'scientificName': 'Epipremnum aureum',
        'description': 'Tanaman hias gantung yang mudah dirawat.',
        'careInstructions': 'Ganti air atau siram saat media tanam mulai kering.',
        'benefits': ['Pembersih udara', 'Menyegarkan ruangan', 'Anti polutan'],
        'waterFrequency': 'Setiap 1 minggu',
        'sunlightRequirement': 'Cahaya rendah hingga sedang',
        'voicePrompt': 'Sirih Gading. Tanaman hias yang sangat bagus untuk membersihkan udara di dalam ruangan.',
        'imageUrl': 'https://firebasestorage.googleapis.com/v0/b/mock/sirih_gading.jpg',
      }
    ];

    for (var plant in mockPlants) {
      // Check if exists first to avoid duplicates
      final query = await plantsCollection.where('name', isEqualTo: plant['name']).get();
      if (query.docs.isEmpty) {
        await plantsCollection.add(plant);
      }
    }
  }

  // Fetch all plants
  Future<List<Plant>> getPlants() async {
    final snapshot = await _firestore.collection('plants').get();
    return snapshot.docs.map((doc) => Plant.fromMap(doc.data(), doc.id)).toList();
  }
}
