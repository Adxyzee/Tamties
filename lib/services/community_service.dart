import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import '../models/community.dart';
import '../models/scan_quota.dart';
import '../models/user.dart';

class CommunityService with ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://projecttamties-jpvmew-default-rtdb.asia-southeast1.firebasedatabase.app/',
  );

  // ── ADMIN CHECK ──────────────────────────────────────────────────────────
  /// Simpan uid admin di Firestore doc: admins/{uid}
  Future<bool> isAdmin(String uid) async {
    final doc = await _db.collection('admins').doc(uid).get();
    return doc.exists;
  }

  // ── COMMUNITY REQUEST ────────────────────────────────────────────────────
  Future<bool> submitCommunityRequest({
    required String communityName,
    required String communityDescription,
    required String iconEmoji,
    required String userId,
    required String userName,
    required String userEmail,
  }) async {
    try {
      await _db.collection('community_requests').add(
        CommunityRequest(
          id: '',
          communityName: communityName,
          communityDescription: communityDescription,
          iconEmoji: iconEmoji,
          requestedBy: userId,
          requestedByName: userName,
          requestedByEmail: userEmail,
          requestedAt: DateTime.now(),
          status: 'pending',
        ).toFirestore(),
      );
      return true;
    } catch (e) {
      debugPrint('submitCommunityRequest error: $e');
      return false;
    }
  }

  Stream<List<CommunityRequest>> getPendingRequests() {
    return _db
        .collection('community_requests')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) {
          final list = snap.docs.map((d) => CommunityRequest.fromFirestore(d)).toList();
          list.sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
          return list;
        });
  }

  Future<bool> approveRequest(CommunityRequest req) async {
    try {
      // 1. Buat community baru
      final commRef = _db.collection('communities').doc();
      final community = Community(
        id: commRef.id,
        name: req.communityName,
        description: req.communityDescription,
        iconEmoji: req.iconEmoji,
        createdBy: req.requestedBy,
        createdByName: req.requestedByName,
        createdAt: DateTime.now(),
        isApproved: true,
        memberIds: [req.requestedBy],
        adminIds: [req.requestedBy],
      );
      await commRef.set(community.toFirestore());

      // 2. Buat channel default #umum
      await _db.collection('channels').add({
        'communityId': commRef.id,
        'name': 'umum',
        'description': 'Channel umum untuk semua anggota',
        'createdAt': Timestamp.now(),
        'lastMessage': null,
        'lastMessageAt': null,
      });

      // 3. Update status request
      await _db.collection('community_requests').doc(req.id).update({
        'status': 'approved',
        'adminNote': 'Komunitas berhasil dibuat',
      });

      return true;
    } catch (e) {
      debugPrint('approveRequest error: $e');
      return false;
    }
  }

  Future<bool> rejectRequest(String requestId, {String? note}) async {
    try {
      await _db.collection('community_requests').doc(requestId).update({
        'status': 'rejected',
        'adminNote': note ?? 'Permintaan ditolak oleh admin',
      });
      return true;
    } catch (e) {
      debugPrint('rejectRequest error: $e');
      return false;
    }
  }

  // ── COMMUNITY ────────────────────────────────────────────────────────────
  Stream<List<Community>> getApprovedCommunities() {
    return _db
        .collection('communities')
        .where('isApproved', isEqualTo: true)
        .snapshots()
        .map((snap) {
          final list = snap.docs.map((d) => Community.fromFirestore(d)).toList();
          list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return list;
        });
  }

  Future<bool> joinCommunity(String communityId, String userId) async {
    try {
      await _db.collection('communities').doc(communityId).update({
        'memberIds': FieldValue.arrayUnion([userId]),
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> leaveCommunity(String communityId, String userId) async {
    try {
      await _db.collection('communities').doc(communityId).update({
        'memberIds': FieldValue.arrayRemove([userId]),
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // ── CHANNELS ─────────────────────────────────────────────────────────────
  Stream<List<CommunityChannel>> getChannels(String communityId) {
    return _db
        .collection('channels')
        .where('communityId', isEqualTo: communityId)
        .snapshots()
        .map((snap) {
          final list = snap.docs.map((d) => CommunityChannel.fromFirestore(d)).toList();
          list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return list;
        });
  }

  Future<bool> addChannel(
      String communityId, String name, String description) async {
    try {
      await _db.collection('channels').add({
        'communityId': communityId,
        'name': name.toLowerCase().replaceAll(' ', '-'),
        'description': description,
        'createdAt': Timestamp.now(),
        'lastMessage': null,
        'lastMessageAt': null,
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // ── MESSAGES ─────────────────────────────────────────────────────────────
  Stream<List<ChatMessage>> getMessages(String channelId) {
    return _rtdb
        .ref('messages/$channelId')
        .onValue
        .map((event) {
          if (event.snapshot.value == null) return [];
          final map = event.snapshot.value as Map<dynamic, dynamic>;
          final list = map.entries.map((e) => 
              ChatMessage.fromRTDB(e.key.toString(), e.value as Map<dynamic, dynamic>)).toList();
          list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return list;
        });
  }

  Future<bool> sendMessage({
    required String channelId,
    required String communityId,
    required String senderId,
    required String senderName,
    required String content,
  }) async {
    if (content.trim().isEmpty) return false;
    try {
      final msg = ChatMessage(
        id: '',
        channelId: channelId,
        communityId: communityId,
        senderId: senderId,
        senderName: senderName,
        content: content.trim(),
        createdAt: DateTime.now(),
      );
      
      // Save to RTDB under messages/$channelId
      final newMessageRef = _rtdb.ref('messages/$channelId').push();
      await newMessageRef.set(msg.toRTDB());

      // Update lastMessage di channel Firestore
      await _db.collection('channels').doc(channelId).update({
        'lastMessage': content.trim(),
        'lastMessageAt': Timestamp.now(),
      });
      return true;
    } catch (e) {
      debugPrint('sendMessage error: $e');
      return false;
    }
  }

  Future<bool> deleteMessage(String channelId, String messageId) async {
    try {
      await _rtdb.ref('messages/$channelId/$messageId').remove();
      return true;
    } catch (e) {
      return false;
    }
  }

  // ── SCAN QUOTA ───────────────────────────────────────────────────────────
  /// Cek apakah user boleh scan
  Future<ScanQuota> getScanQuota(String userId) async {
    final doc = await _db.collection('scan_quotas').doc(userId).get();
    if (!doc.exists) {
      debugPrint('getScanQuota: no quota doc for userId=$userId, returning empty');
      return ScanQuota(
        userId: userId,
        totalQuota: 0,
        usedQuota: 0,
        scanEnabled: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
    final quota = ScanQuota.fromFirestore(doc);
    debugPrint('getScanQuota: userId=$userId, total=${quota.totalQuota}, used=${quota.usedQuota}, enabled=${quota.scanEnabled}, canScan=${quota.canScan}');
    return quota;
  }

  /// Set kuota scan untuk user (admin only)
  Future<bool> setScanQuota({
    required String userId,
    required int totalQuota,
    required bool scanEnabled,
  }) async {
    try {
      await _db.collection('scan_quotas').doc(userId).set({
        'totalQuota': totalQuota,
        'usedQuota': 0,
        'scanEnabled': scanEnabled,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('setScanQuota OK: userId=$userId, totalQuota=$totalQuota, scanEnabled=$scanEnabled');
      return true;
    } catch (e) {
      debugPrint('setScanQuota error: $e');
      return false;
    }
  }

  /// Tambah usedQuota saat user melakukan scan
  Future<bool> incrementScanUsage(String userId) async {
    try {
      debugPrint('incrementScanUsage: incrementing for userId=$userId');
      await _db.collection('scan_quotas').doc(userId).set({
        'usedQuota': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('incrementScanUsage: success for userId=$userId');
      return true;
    } catch (e) {
      debugPrint('incrementScanUsage error: $e');
      return false;
    }
  }

  /// Reset kuota user (set usedQuota = 0)
  Future<bool> resetScanQuota(String userId) async {
    try {
      await _db.collection('scan_quotas').doc(userId).set({
        'usedQuota': 0,
        'lastReset': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('resetScanQuota error: $e');
      return false;
    }
  }

  /// Toggle scan on/off untuk user
  Future<bool> toggleScanAccess(String userId, bool enabled) async {
    try {
      await _db.collection('scan_quotas').doc(userId).set({
        'scanEnabled': enabled,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('toggleScanAccess error: $e');
      return false;
    }
  }

  /// Stream semua scan quotas (admin dashboard)
  Stream<List<ScanQuota>> getAllScanQuotas() {
    return _db.collection('scan_quotas').snapshots().map((snap) {
      return snap.docs.map((d) => ScanQuota.fromFirestore(d)).toList();
    });
  }

  // ── API USAGE TRACKING ────────────────────────────────────────────────────
  /// Catat penggunaan API
  Future<void> trackApiUsage(String service) async {
    final today = DateTime.now();
    final dateKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final docId = '${service}_$dateKey';

    try {
      await _db.collection('api_usage').doc(docId).set({
        'service': service,
        'usedToday': FieldValue.increment(1),
        'date': Timestamp.fromDate(DateTime(today.year, today.month, today.day)),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('trackApiUsage error: $e');
    }
  }

  /// Set daily limit untuk API service
  Future<void> setApiDailyLimit(String service, int limit) async {
    final today = DateTime.now();
    final dateKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final docId = '${service}_$dateKey';

    try {
      await _db.collection('api_usage').doc(docId).set({
        'service': service,
        'dailyLimit': limit,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('setApiDailyLimit error: $e');
    }
  }

  /// Stream API usage hari ini (admin dashboard)
  Stream<List<ApiUsage>> getApiUsageToday() {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _db
        .collection('api_usage')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('date', isLessThan: Timestamp.fromDate(endOfDay))
        .snapshots()
        .map((snap) {
      return snap.docs.map((d) {
        final data = d.data();
        return ApiUsage.fromMap(data);
      }).toList();
    });
  }

  /// Get total registered users count
  Future<int> getTotalUsers() async {
    final snap = await _db.collection('users').get();
    return snap.docs.length;
  }

  /// Stream semua user untuk dashboard admin
  Stream<List<AppUser>> getAllUsers() {
    return _db.collection('users').snapshots().map((snap) {
      return snap.docs.map((d) => AppUser.fromFirestore(d)).toList();
    });
  }

  /// Get total communities count
  Future<int> getTotalCommunities() async {
    final snap = await _db.collection('communities').where('isApproved', isEqualTo: true).get();
    return snap.docs.length;
  }

  /// Get total pending requests count
  Future<int> getPendingRequestCount() async {
    final snap = await _db.collection('community_requests').where('status', isEqualTo: 'pending').get();
    return snap.docs.length;
  }

  /// Hapus komunitas (admin only)
  Future<bool> deleteCommunity(String communityId) async {
    try {
      // Hapus komunitas
      await _db.collection('communities').doc(communityId).delete();
      
      // Hapus semua channel terkait
      final channels = await _db
          .collection('channels')
          .where('communityId', isEqualTo: communityId)
          .get();
      
      for (final channel in channels.docs) {
        await _db.collection('messages').where('channelId', isEqualTo: channel.id).get().then(
          (messages) => messages.docs.forEach((msg) => msg.reference.delete()),
        );
        await channel.reference.delete();
      }
      
      // Hapus produk affiliate terkait
      final products = await _db
          .collection('affiliate_products')
          .where('communityId', isEqualTo: communityId)
          .get();
      
      for (final product in products.docs) {
        await product.reference.delete();
      }
      
      debugPrint('CommunityService: Community $communityId deleted successfully');
      return true;
    } catch (e) {
      debugPrint('CommunityService: Failed to delete community $communityId - $e');
      return false;
    }
  }
}
