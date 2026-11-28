import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../model/application_model.dart';
import '../model/job_model.dart';
import '../model/user_role.dart';
import '../services/application_service.dart';
import '../services/auth_service.dart';
import '../services/job_service.dart';
import '../services/jsearch_service.dart';
import '../model/notification_model.dart';
import '../services/notification_service.dart';
import '../view/screens/profile/edit_profile_screen.dart';
import '../view/screens/jobs/job_web_view_screen.dart';
import 'user_controller.dart';

/// All jobs, the match score of each one and the user's job tracker.
class JobsController extends GetxController {
  final jobs = <JobModel>[];
  final statuses = <String, JobStatus>{};

  /// The seeker's applications by job id (status + interview details).
  final applications = <String, ApplicationModel>{};
  bool isLoading = true;

  // Online jobs from JSearch. Fetched once per sign-in because the free plan
  // only allows 200 requests a month.
  final _online = <JobModel>[];
  bool _onlineLoaded = false;

  @override
  void onInit() {
    super.onInit();
    loadJobs();
  }

  /// Reads the jobs from Firestore. Pass [showLoading] false to keep the
  /// current list on screen while refreshing (pull-to-refresh).
  Future<void> loadJobs({bool showLoading = true}) async {
    // At app start Firebase has not restored the sign-in yet: wait for
    // openHome() after login, which calls loadJobs() again.
    if (AuthService.currentUser == null) {
      isLoading = false;
      update();
      return;
    }
    if (showLoading) {
      isLoading = true;
      update();
    }
    try {
      final fetched = await JobService.fetchJobs();
      await _loadOnlineJobs();
      jobs
        ..clear()
        ..addAll(fetched)
        ..addAll(_online);
      await loadApplications();
    } catch (e) {
      Get.snackbar('Could not load jobs', '$e');
    } finally {
      isLoading = false;
      update();
    }
  }

  /// Jobs from JSearch, only for a signed-in job seeker and only once.
  Future<void> _loadOnlineJobs() async {
    if (_onlineLoaded || AuthService.currentUser == null) return;
    if (!Get.isRegistered<UserController>()) return;
    final user = Get.find<UserController>();
    if (user.role != UserRole.seeker) return;

    try {
      final skill = user.skills.isEmpty ? 'software' : user.skills.first;
      var found = await JSearchService.search('$skill jobs in Karachi');
      // Nothing for that skill in Karachi: one wider search in Pakistan.
      if (found.isEmpty) found = await JSearchService.search('$skill jobs in Pakistan');
      _online
        ..clear()
        ..addAll(found);
      _onlineLoaded = true;
    } catch (e) {
      Get.snackbar('Online jobs not loaded', '$e');
    }
  }

  // ---- Matching ----

  Set<String> get _mySkills =>
      Get.find<UserController>().skills.map((s) => s.toLowerCase()).toSet();

  List<String> matchedSkills(JobModel job) =>
      job.requiredSkills.where((s) => _mySkills.contains(s.toLowerCase())).toList();

  List<String> missingSkills(JobModel job) =>
      job.requiredSkills.where((s) => !_mySkills.contains(s.toLowerCase())).toList();

  /// Matched skills divided by required skills, as a whole percent.
  int matchPercent(JobModel job) {
    if (job.requiredSkills.isEmpty) return 0;
    return (matchedSkills(job).length * 100 / job.requiredSkills.length).round();
  }

  /// A job seeker can apply only when MORE than this percent of the job's
  /// skills match. 0-50% match = cannot apply.
  static const minMatchToApply = 50;

  /// False when the match is 0-50%. Jobs that list no skills are allowed.
  bool canApply(JobModel job) =>
      job.requiredSkills.isEmpty || matchPercent(job) > minMatchToApply;

  int _byMatch(JobModel a, JobModel b) {
    final diff = matchPercent(b).compareTo(matchPercent(a));
    return diff != 0 ? diff : a.title.compareTo(b.title);
  }

  List<JobModel> get rankedJobs => [...jobs]..sort(_byMatch);

  /// The job that fits the user best. null when no job matches at all
  /// (0%), because a job with no matching skill is not a "best match".
  JobModel? get bestMatch {
    final ranked = rankedJobs;
    if (ranked.isEmpty || matchPercent(ranked.first) == 0) return null;
    return ranked.first;
  }

  int get matchCount => jobs.where((j) => matchPercent(j) >= 70).length;

  /// Skills that the posted jobs ask for most and the user does not have
  /// yet (at most 4). Used to suggest what to learn.
  List<String> get inDemandSkills {
    final mine = _mySkills;
    final counts = <String, int>{};
    final names = <String, String>{}; // lowercase -> original spelling

    for (final job in jobs) {
      for (final skill in job.requiredSkills) {
        final key = skill.toLowerCase();
        if (mine.contains(key)) continue;
        counts[key] = (counts[key] ?? 0) + 1;
        names.putIfAbsent(key, () => skill);
      }
    }

    final keys = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return [for (final key in keys.take(4)) names[key]!];
  }

  // ---- Tracker ----

  JobStatus? statusOf(JobModel job) => statuses[job.id];

  bool isSaved(JobModel job) => statuses.containsKey(job.id);

  /// Saves a new job, or un-saves it if it is only "saved" so far.
  void toggleSave(JobModel job) {
    final status = statuses[job.id];
    if (status == null) {
      statuses[job.id] = JobStatus.saved;
    } else if (status == JobStatus.saved) {
      statuses.remove(job.id);
    }
    update();
  }

  /// Reads the user's applications from Firestore. Their status (set by
  /// the employer) replaces the local one; locally saved jobs are kept.
  Future<void> loadApplications() async {
    if (AuthService.currentUser == null) return;
    try {
      final mine = await ApplicationService.fetchMine();
      statuses.removeWhere((_, status) => status != JobStatus.saved);
      applications.clear();
      for (final app in mine) {
        statuses[app.jobId] = app.status.jobStatus;
        applications[app.jobId] = app;
      }
    } catch (e) {
      Get.snackbar('Could not load your applications', '$e');
    }
  }

  /// Sends a real application to the employer.
  Future<void> apply(JobModel job) async {
    if (!canApply(job)) {
      Get.snackbar(
        'Match too low',
        'You match ${matchPercent(job)}% of this job. You need more than '
            '$minMatchToApply% to apply. Add the missing skills first.',
      );
      return;
    }

    // Online jobs are applied for on the job's own website, shown inside the
    // app in a WebView.
    if (job.isExternal) {
      await JobWebViewScreen.open(job);
      return;
    }

    final current = statuses[job.id];
    if (current != null && current != JobStatus.saved) return; // already applied
    if (job.postedBy.isEmpty) {
      Get.snackbar('Cannot apply', 'This job does not accept applications.');
      return;
    }

    final user = Get.find<UserController>();

    // The employer needs a CV and a way to contact the person.
    final missing = [
      if (!user.hasName) 'Full name',
      if (user.details.phone.isEmpty) 'Phone number',
      if (!user.hasCv) 'CV',
    ];
    if (missing.isNotEmpty) {
      _askToCompleteProfile(missing);
      return;
    }

    try {
      await ApplicationService.apply(
        job: job,
        name: user.name,
        email: user.email,
        skills: List<String>.of(user.skills),
        details: user.details,
      );
      statuses[job.id] = JobStatus.applied;
      update();
      Get.snackbar('Application sent', 'You applied for ${job.title}.');
      NotificationService.send(
        to: job.postedBy,
        type: NotificationType.status,
        applicationId: '${job.id}_${AuthService.currentUser!.uid}',
        jobId: job.id,
        title: 'New applicant',
        message: '${user.name} applied for ${job.title}. Open Applicants to see the CV.',
      );
    } catch (e) {
      Get.snackbar('Could not apply', '$e');
    }
  }

  void _askToCompleteProfile(List<String> missing) {
    Get.dialog(
      AlertDialog(
        title: const Text('Complete your profile'),
        content: Text(
          'Employers need this before you can apply:\n• ${missing.join('\n• ')}',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Later')),
          TextButton(
            onPressed: () {
              Get.back();
              Get.to(() => const EditProfileScreen());
            },
            child: const Text('Complete now'),
          ),
        ],
      ),
    );
  }

  // ---- Interviews ----

  ApplicationModel? applicationFor(JobModel job) => applications[job.id];

  ApplicationModel? applicationById(String id) =>
      applications.values.where((a) => a.id == id).firstOrNull;

  JobModel? jobById(String id) => jobs.where((j) => j.id == id).firstOrNull;

  /// Scheduled interviews that have not passed yet (from 2 hours ago),
  /// soonest first.
  List<ApplicationModel> get upcomingInterviews {
    final from = DateTime.now().subtract(const Duration(hours: 2));
    return applications.values
        .where((a) =>
            a.status == ApplicationStatus.interviewing &&
            a.interviewAt != null &&
            a.interviewAt!.isAfter(from))
        .toList()
      ..sort((a, b) => a.interviewAt!.compareTo(b.interviewAt!));
  }

  /// "I'll attend": saves it and tells the employer.
  Future<void> confirmInterview(ApplicationModel app) async {
    if (app.interviewConfirmed) return;
    try {
      await ApplicationService.confirmInterview(app.id);
      app.interviewConfirmed = true;
      update();
      Get.snackbar('Confirmed', 'The employer knows you will attend. Good luck!');
      NotificationService.send(
        to: app.employerId,
        type: NotificationType.status,
        applicationId: app.id,
        jobId: app.jobId,
        title: 'Interview confirmed',
        message: '${app.displayName} will attend the interview for ${app.jobTitle}.',
      );
    } catch (e) {
      Get.snackbar('Could not confirm', '$e');
    }
  }

  void removeTracking(JobModel job) {
    statuses.remove(job.id);
    update();
  }

  void clearTracking() {
    statuses.clear();
    applications.clear();
    _online.clear();
    _onlineLoaded = false;
    update();
  }

  List<JobModel> jobsWithStatus(JobStatus status) =>
      rankedJobs.where((j) => statuses[j.id] == status).toList();

  int countWithStatus(JobStatus status) => jobsWithStatus(status).length;
}
