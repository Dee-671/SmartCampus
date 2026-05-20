import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class SyncService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection for global synchronization triggers
  static const String _syncCollection = 'system_sync';
  
  /// Listen for synchronization events for a specific class or globally.
  /// This fulfills the "real-time sync" requirement by providing a stream
  /// that dashboards can subscribe to.
  static Stream<DocumentSnapshot> getSyncStream({String classId = 'global'}) {
    return _firestore
        .collection(_syncCollection)
        .doc(classId.toUpperCase().trim())
        .snapshots();
  }

  /// Trigger a synchronization event.
  /// Call this whenever a student is linked or data is updated in MySQL.
  static Future<void> triggerSync({String classId = 'global'}) async {
    try {
      await _firestore
          .collection(_syncCollection)
          .doc(classId.toUpperCase().trim())
          .set({
        'last_updated': FieldValue.serverTimestamp(),
        'updated_by': 'system_service',
      }, SetOptions(merge: true));
      debugPrint("✅ SyncService: Triggered real-time sync for $classId");
    } catch (e) {
      debugPrint("⚠️ SyncService: Failed to trigger sync: $e");
    }
  }

  /// Helper to trigger sync for all relevant classes if needed.
  static Future<void> triggerGlobalSync() => triggerSync(classId: 'global');
}
