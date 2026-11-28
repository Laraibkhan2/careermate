import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../model/notification_model.dart';
import '../model/user_role.dart';

/// Reads and writes the `notifications` collection (the in-app alerts).
class NotificationService {
  NotificationService._();

  static final _col = FirebaseFirestore.instance.collection('notifications');

  /// Sends an alert to one user (uid) or a group (see [Audience]).
  /// Never throws: an alert must not break applying or posting.
  static Future<void> send({
    required String to,
    required NotificationType type,
    required String title,
    required String message,
    String applicationId = '',
    String jobId = '',
  }) async {
    if (to.isEmpty) return;
    try {
      await _col.add({
        'to': to,
        if (applicationId.isNotEmpty) 'applicationId': applicationId,
        if (jobId.isNotEmpty) 'jobId': jobId,
        'type': type.name,
        'title': title,
        'message': message,
        'readBy': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('NotificationService.send failed: $e');
    }
  }

  /// Live alerts for this user: their own ones plus the ones for everybody
  /// and for their role. Two queries, because Firestore cannot OR them.
  static List<Stream<QuerySnapshot<Map<String, dynamic>>>> watch(
    String uid,
    UserRole? role,
  ) {
    final groups = [
      Audience.all,
      if (role == UserRole.seeker) Audience.seekers,
      if (role == UserRole.employer) Audience.employers,
    ];
    return [
      _col.where('to', isEqualTo: uid).limit(50).snapshots(),
      _col.where('to', whereIn: groups).limit(50).snapshots(),
    ];
  }

  static Future<void> markRead(String id, String uid) {
    return _col.doc(id).update({
      'readBy': FieldValue.arrayUnion([uid]),
    });
  }
}
