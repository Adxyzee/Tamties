import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/plant_progress.dart';

class PlantService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _plantsKey = 'user_plants_';

  /// Mendapatkan progress tanaman untuk user
  Stream<List<PlantProgress>> getUserPlants(String userId) {
    return _db
        .collection('plant_progress')
        .where('userId', isEqualTo: userId)
        .orderBy('plantNumber')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => PlantProgress.fromFirestore(doc))
              .toList();
        })
        .handleError((error) async {
          debugPrint('PlantService: Stream error - $error');
          // Jika permission denied, fallback ke local storage
          if (error.toString().contains('permission-denied') || 
              error.toString().contains('PERMISSION_DENIED')) {
            debugPrint('PlantService: Fallback to local storage due to permission denied');
            return await _getLocalPlants(userId);
          }
          throw error;
        });
  }

  /// Mendapatkan tanaman dari local storage
  Future<List<PlantProgress>> _getLocalPlants(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final plantsJson = prefs.getString('$_plantsKey$userId');
      
      if (plantsJson != null) {
        final List<dynamic> plantsList = json.decode(plantsJson);
        return plantsList.map((plantJson) => 
          PlantProgress.fromJson(Map<String, dynamic>.from(plantJson))
        ).toList();
      }
      
      // Jika tidak ada di local storage, buat tanaman default
      return _createDefaultPlants(userId);
    } catch (e) {
      debugPrint('PlantService: Error getting local plants - $e');
      return _createDefaultPlants(userId);
    }
  }

  /// Membuat tanaman default untuk fallback
  List<PlantProgress> _createDefaultPlants(String userId) {
    return List.generate(3, (index) => PlantProgress(
      id: 'local_${userId}_${index + 1}',
      userId: userId,
      plantNumber: index + 1,
      currentStage: PlantStage.seed,
      dailyWaterCount: 0,
      totalWaterCount: 0,
      lastWaterDate: DateTime.now(),
      createdAt: DateTime.now(),
      isCompleted: false,
      coinsEarned: 0,
    ));
  }

  /// Inisialisasi tanaman baru untuk user
  Future<void> initializeUserPlants(String userId) async {
    try {
      final existingPlants = await _db
          .collection('plant_progress')
          .where('userId', isEqualTo: userId)
          .get();

      // Jika sudah ada tanaman, tidak perlu inisialisasi
      if (existingPlants.docs.isNotEmpty) {
        debugPrint('PlantService: User $userId already has plants');
        return;
      }

      // Buat 3 tanaman baru
      for (int i = 1; i <= 3; i++) {
        final plant = PlantProgress(
          id: _db.collection('plant_progress').doc().id,
          userId: userId,
          plantNumber: i,
          currentStage: PlantStage.seed,
          dailyWaterCount: 0,
          totalWaterCount: 0,
          lastWaterDate: DateTime.now(),
          createdAt: DateTime.now(),
          isCompleted: false,
          coinsEarned: 0,
        );

        await _db.collection('plant_progress').doc(plant.id).set(plant.toFirestore());
      }

      debugPrint('PlantService: Initialized 3 plants for user $userId');
    } catch (e) {
      debugPrint('PlantService: Failed to initialize plants - $e');
      // Jika permission denied, jangan rethrow, biarkan continue dengan empty plants
      if (e.toString().contains('permission-denied') || e.toString().contains('PERMISSION_DENIED')) {
        debugPrint('PlantService: Permission denied - user cannot access plant_progress collection');
        return; // Jangan rethrow untuk permission denied
      }
      rethrow;
    }
  }

  /// Siram tanaman
  Future<PlantProgress?> waterPlant(String plantId) async {
    try {
      final doc = await _db.collection('plant_progress').doc(plantId).get();
      if (!doc.exists) return null;

      final plant = PlantProgress.fromFirestore(doc);
      
      // Cek apakah bisa siram
      if (!plant.canWater) {
        debugPrint('PlantService: Cannot water plant $plantId - limit reached');
        return plant;
      }

      // Reset daily count jika hari baru
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final lastWaterDay = DateTime(plant.lastWaterDate.year, plant.lastWaterDate.month, plant.lastWaterDate.day);
      
      int newDailyCount = plant.dailyWaterCount;
      DateTime newLastWaterDate = now;
      
      if (!today.isAtSameMomentAs(lastWaterDay)) {
        newDailyCount = 1; // Reset untuk hari baru
      } else {
        newDailyCount++;
      }

      int newTotalCount = plant.totalWaterCount + 1;
      PlantStage newStage = plant.currentStage;

      // Cek apakah siap naik stage
      if (newDailyCount >= 1 && plant.currentStage.level < PlantStage.harvest.level) {
        newStage = PlantStage.fromLevel(plant.currentStage.level + 1);
        debugPrint('PlantService: Plant $plantId advanced to ${newStage.displayName}');
      }

      // Cek apakah sudah selesai (panen)
      bool isCompleted = false;
      int coinsEarned = plant.coinsEarned;
      
      if (newStage == PlantStage.harvest && !plant.isCompleted) {
        isCompleted = true;
        coinsEarned = 20; // Berikan 20 koin saat panen
        debugPrint('PlantService: Plant $plantId harvested! Earned $coinsEarned coins');
      }

      final updatedPlant = plant.copyWith(
        dailyWaterCount: newDailyCount,
        totalWaterCount: newTotalCount,
        lastWaterDate: newLastWaterDate,
        currentStage: newStage,
        isCompleted: isCompleted,
        coinsEarned: coinsEarned,
        harvestedAt: isCompleted ? now : plant.harvestedAt,
      );

      await _db.collection('plant_progress').doc(plantId).update(updatedPlant.toFirestore());
      
      return updatedPlant;
    } catch (e) {
      debugPrint('PlantService: Failed to water plant $plantId - $e');
      return null;
    }
  }

  /// Reset daily count untuk semua tanaman user (dipanggil setiap hari)
  Future<void> resetDailyWaterCount(String userId) async {
    try {
      final plants = await _db
          .collection('plant_progress')
          .where('userId', isEqualTo: userId)
          .get();

      for (final doc in plants.docs) {
        await doc.reference.update({'dailyWaterCount': 0});
      }

      debugPrint('PlantService: Reset daily water count for user $userId');
    } catch (e) {
      debugPrint('PlantService: Failed to reset daily count - $e');
    }
  }

  /// Mendapatkan total koin user
  Future<int> getUserTotalCoins(String userId) async {
    try {
      final plants = await _db
          .collection('plant_progress')
          .where('userId', isEqualTo: userId)
          .get();

      int totalCoins = 0;
      for (final doc in plants.docs) {
        final plant = PlantProgress.fromFirestore(doc);
        totalCoins += plant.coinsEarned;
      }

      return totalCoins;
    } catch (e) {
      debugPrint('PlantService: Failed to get user coins - $e');
      return 0;
    }
  }

  /// Mendapatkan statistik tanaman untuk admin dashboard
  Future<Map<String, dynamic>> getPlantStatistics() async {
    try {
      final allPlants = await _db.collection('plant_progress').get();
      
      int totalPlants = allPlants.docs.length;
      int completedPlants = 0;
      int totalCoins = 0;
      Map<PlantStage, int> stageDistribution = {};

      for (final doc in allPlants.docs) {
        final plant = PlantProgress.fromFirestore(doc);
        
        if (plant.isCompleted) completedPlants++;
        totalCoins += plant.coinsEarned;
        
        stageDistribution[plant.currentStage] = 
            (stageDistribution[plant.currentStage] ?? 0) + 1;
      }

      return {
        'totalPlants': totalPlants,
        'completedPlants': completedPlants,
        'activePlants': totalPlants - completedPlants,
        'totalCoins': totalCoins,
        'stageDistribution': stageDistribution,
      };
    } catch (e) {
      debugPrint('PlantService: Failed to get statistics - $e');
      return {};
    }
  }

  /// Mendapatkan semua user dengan total koin untuk admin dashboard
  Future<List<Map<String, dynamic>>> getAllUsersWithCoins() async {
    try {
      final users = await _db.collection('users').get();
      List<Map<String, dynamic>> usersWithCoins = [];

      for (final userDoc in users.docs) {
        final userId = userDoc.id;
        final userData = userDoc.data();
        
        final totalCoins = await getUserTotalCoins(userId);
        
        usersWithCoins.add({
          'userId': userId,
          'name': userData['name'] ?? 'Unknown',
          'email': userData['email'] ?? '',
          'totalCoins': totalCoins,
          'role': userData['role'] ?? 'user',
        });
      }

      // Sort by coins descending
      usersWithCoins.sort((a, b) => b['totalCoins'].compareTo(a['totalCoins']));
      
      return usersWithCoins;
    } catch (e) {
      debugPrint('PlantService: Failed to get users with coins - $e');
      return [];
    }
  }
}
