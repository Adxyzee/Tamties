/// Script restore collection 'admins' di Firestore.
/// 
/// CARA PAKAI:
/// 1. Pastikan kamu sudah tau UID admin kamu (bisa cek di Firebase Console → Authentication)
/// 2. Ganti nilai ADMIN_UID di bawah dengan UID kamu
/// 3. Panggil RestoreAdminCollection.run() sekali saja dari mana saja
///    (misalnya dari tombol tersembunyi di SplashScreen, atau langsung dari main() saat debug)
///
/// Atau pakai cara manual di Firebase Console (lihat komentar di bawah).

import 'package:cloud_firestore/cloud_firestore.dart';

class RestoreAdminCollection {
  /// Ganti list ini dengan UID admin yang ingin di-restore.
  /// UID bisa dilihat di: Firebase Console → Authentication → Users → kolom "User UID"
  static const List<String> adminUids = [
    // Contoh: 'ABC123xyzUID456', 'DEF789adminUID'
    // GANTI DENGAN UID ADMIN KAMU
  ];

  static Future<void> run() async {
    if (adminUids.isEmpty) {
      print('[RestoreAdmin] ⚠️  adminUids kosong! Isi dulu UID admin di file ini.');
      return;
    }

    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    for (final uid in adminUids) {
      final ref = db.collection('admins').doc(uid);
      batch.set(ref, {
        'uid': uid,
        'role': 'admin',
        'restoredAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    await batch.commit();
    print('[RestoreAdmin] ✅ Collection admins berhasil di-restore untuk ${adminUids.length} UID.');
  }
}
