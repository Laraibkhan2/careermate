import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../model/notification_model.dart';
import '../model/user_role.dart';
import '../model/application_model.dart';
import '../services/notification_service.dart';
import '../view/screens/interview/interview_prep_screen.dart';
import '../view/screens/jobs/job_detail_screen.dart';
import 'applicants_controller.dart';
import 'jobs_controller.dart';
import 'main_controller.dart';
import 'user_controller.dart';

/// The signed-in user's alerts, live from Firestore.
class NotificationsController extends GetxController {
  final items = <NotificationModel>[];
  String? _uid;

  final _subs = <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];

  /// Results of each query, merged into [items].
  final _byQuery = <int, List<NotificationModel>>{};

  /// Call after sign-in, once the role is known.
  void start(String uid, UserRole? role) {
    stop();
    _uid = uid;
    final streams = NotificationService.watch(uid, role);
    for (final (i, stream) in streams.indexed) {
      _subs.add(
        stream.listen(
          (snap) {
            _byQuery[i] = [
              for (final doc in snap.docs) NotificationModel.fromFirestore(doc, uid),
            ];
            _merge();
          },
          onError: (Object e) => debugPrint('Notifications query $i failed: $e'),
        ),
      );
    }
  }

  /// Call on logout.
  void stop() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();
    _byQuery.clear();
    items.clear();
    _uid = null;
    update();
  }

  void _merge() {
    final all = {for (final list in _byQuery.values) for (final n in list) n.id: n};
    items
      ..clear()
      ..addAll(all.values)
      ..sort((a, b) {
        // Newest first; a just-written alert (no server time yet) on top.
        final x = a.createdAt?.millisecondsSinceEpoch ?? 9999999999999;
        final y = b.createdAt?.millisecondsSinceEpoch ?? 9999999999999;
        return y.compareTo(x);
      });
    update();
  }

  int get unreadCount => items.where((n) => !n.isRead).length;

  List<NotificationModel> get today => items.where((n) => n.isToday).toList();

  List<NotificationModel> get earlier => items.where((n) => !n.isToday).toList();

  Future<void> markRead(NotificationModel item) async {
    final uid = _uid;
    if (item.isRead || uid == null) return;
    item.isRead = true;
    update();
    try {
      await NotificationService.markRead(item.id, uid);
    } catch (e) {
      debugPrint('markRead failed: $e');
    }
  }

  /// Tap on an alert: mark it read and open what it is about.
  ///
  /// Job seeker: interview / offer -> interview screen, other application
  /// news -> that job, new job -> that job, welcome -> profile.
  /// Employer: new applicant / interview confirmed -> that applicant's
  /// details, anything else -> applicants or post job.
  Future<void> open(NotificationModel item) async {
    markRead(item);
    final main = Get.find<MainController>();
    if (Get.find<UserController>().isEmployer) {
      _openForEmployer(item, main);
    } else {
      await _openForSeeker(item, main);
    }
  }

  // Employer tabs: 0 My Jobs, 1 Post Job, 2 Applicants, 3 Alerts, 4 Profile.
  void _openForEmployer(NotificationModel item, MainController main) {
    if (item.applicationId.isNotEmpty) {
      ApplicantsController.openWithJobId = item.jobId.isEmpty ? null : item.jobId;
      ApplicantsController.openApplicationId = item.applicationId;
      main.setIndex(2);
    } else if (item.type == NotificationType.status) {
      main.setIndex(2);
    } else {
      main.setIndex(1); // welcome -> post a job
    }
  }

  // Seeker tabs: 0 Home, 1 Jobs, 2 My jobs, 3 Alerts, 4 Profile.
  Future<void> _openForSeeker(NotificationModel item, MainController main) async {
    final jobs = Get.find<JobsController>();

    if (item.applicationId.isNotEmpty) {
      var app = jobs.applicationById(item.applicationId);
      if (app == null) {
        await jobs.loadApplications(); // the alert may be newer than the list
        jobs.update();
        app = jobs.applicationById(item.applicationId);
      }
      if (app != null &&
          (app.status == ApplicationStatus.interviewing ||
              app.status == ApplicationStatus.hired)) {
        InterviewPrepScreen.open(app);
        return;
      }
      final job = jobs.jobById(app?.jobId ?? item.jobId);
      if (job != null) {
        JobDetailScreen.open(job);
      } else {
        main.setIndex(2); // My jobs tracker
      }
      return;
    }

    if (item.jobId.isNotEmpty) {
      var job = jobs.jobById(item.jobId);
      if (job == null) {
        await jobs.loadJobs(showLoading: false); // a job posted a moment ago
        job = jobs.jobById(item.jobId);
      }
      if (job != null) {
        JobDetailScreen.open(job);
      } else {
        Get.snackbar('Job not found', 'This job may have been removed.');
      }
      return;
    }

    switch (item.type) {
      case NotificationType.match:
        main.setIndex(1); // Jobs
      case NotificationType.status:
        main.setIndex(2); // My jobs
      case NotificationType.general:
      case NotificationType.reminder:
        main.setIndex(4); // Profile
    }
  }

  Future<void> markAllRead() async {
    for (final item in items.where((n) => !n.isRead).toList()) {
      await markRead(item);
    }
  }

  @override
  void onClose() {
    stop();
    super.onClose();
  }
}
