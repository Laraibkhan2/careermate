import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/time_ago.dart';

/// match = new job, status = application news, reminder, general = news
/// from the CareerMate team.
enum NotificationType {
  match,
  status,
  reminder,
  general;

  static NotificationType fromName(Object? name) =>
      values.where((t) => t.name == name).firstOrNull ?? general;
}

/// Who an alert is for: one user (their uid), or a whole group.
abstract final class Audience {
  static const all = 'all';
  static const seekers = 'seekers';
  static const employers = 'employers';
}

/// One document of the `notifications` collection.
///
///   to        uid of one user, or "all" / "seekers" / "employers"
///   type      match | status | reminder | general
///   title, message, createdAt
///   readBy    uids of the users who opened it
class NotificationModel {
  NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.applicationId = '',
    this.jobId = '',
  });

  final String id;
  final NotificationType type;
  final String title;
  final String message;
  final DateTime? createdAt;
  bool isRead;

  /// Set on application alerts, so a tap can open that application
  /// (e.g. the interview preparation screen).
  final String applicationId;

  /// Set on job alerts ("New job"), so a tap opens that job.
  final String jobId;

  String get time => timeAgo(createdAt);

  bool get isToday {
    final date = createdAt;
    if (date == null) return true; // just written, server time not back yet
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  factory NotificationModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String myUid,
  ) {
    final data = doc.data() ?? {};
    return NotificationModel(
      id: doc.id,
      type: NotificationType.fromName(data['type']),
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      isRead: List<String>.from(data['readBy'] ?? const []).contains(myUid),
      applicationId: data['applicationId'] ?? '',
      jobId: data['jobId'] ?? '',
    );
  }
}
