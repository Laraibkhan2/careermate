import 'package:get/get.dart';

import '../model/application_model.dart';
import '../model/job_model.dart';
import '../model/notification_model.dart';
import '../services/application_service.dart';
import '../services/job_service.dart';
import '../services/notification_service.dart';
import '../utils/date_text.dart';
import '../view/screens/employer/applicant_detail_screen.dart';
import '../view/screens/employer/schedule_interview_sheet.dart';

/// How the applicant list is ordered.
enum ApplicantSort {
  bestMatch('Best match'),
  newest('Newest first'),
  oldest('Oldest first'),
  name('Name (A-Z)');

  const ApplicantSort(this.label);

  final String label;
}

/// Applications received by the signed-in employer, with a filter per job,
/// a filter per status and a sort order. Best match comes first by default.
class ApplicantsController extends GetxController {
  final applications = <ApplicationModel>[];
  bool isLoading = true;

  /// The employer's jobs by id, used for the job filter and the match score.
  final jobs = <String, JobModel>{};

  /// null = all jobs.
  String? selectedJobId;

  /// null = every status.
  ApplicationStatus? selectedStatus;

  ApplicantSort sort = ApplicantSort.bestMatch;

  /// Set before opening the Applicants tab to show one job only
  /// ("View applicants" on a job).
  static String? openWithJobId;

  /// Set to open one applicant's details as soon as the list has loaded
  /// (tap on a "New applicant" alert).
  static String? openApplicationId;

  @override
  void onInit() {
    super.onInit();
    selectedJobId = openWithJobId;
    openWithJobId = null;
    load();
  }

  Future<void> load({bool showLoading = true}) async {
    if (showLoading) {
      isLoading = true;
      update();
    }
    try {
      final results = await Future.wait([
        ApplicationService.fetchForEmployer(),
        JobService.fetchMyJobs(),
      ]);
      applications
        ..clear()
        ..addAll(results[0] as List<ApplicationModel>);
      jobs
        ..clear()
        ..addEntries([
          for (final job in results[1] as List<JobModel>) MapEntry(job.id, job),
        ]);
      if (selectedJobId != null && !jobs.containsKey(selectedJobId)) {
        selectedJobId = null;
      }
      final openId = openApplicationId;
      openApplicationId = null;
      if (openId != null) {
        final app = applications.where((a) => a.id == openId).firstOrNull;
        if (app != null) {
          // After this frame, so the list is on screen behind it.
          Future.microtask(() => ApplicantDetailScreen.open(app));
        } else {
          Get.snackbar('Not found', 'This application no longer exists.');
        }
      }
    } catch (e) {
      Get.snackbar('Could not load applicants', '$e');
    } finally {
      isLoading = false;
      update();
    }
  }

  // ---- Match ----

  List<String> _required(ApplicationModel app) =>
      jobs[app.jobId]?.requiredSkills ?? const [];

  Set<String> _has(ApplicationModel app) =>
      app.seekerSkills.map((s) => s.toLowerCase()).toSet();

  List<String> matchedSkills(ApplicationModel app) {
    final has = _has(app);
    return _required(app).where((s) => has.contains(s.toLowerCase())).toList();
  }

  List<String> missingSkills(ApplicationModel app) {
    final has = _has(app);
    return _required(app).where((s) => !has.contains(s.toLowerCase())).toList();
  }

  /// Share of the job's required skills the applicant has, 0-100.
  int matchPercent(ApplicationModel app) {
    final required = _required(app);
    if (required.isEmpty) return 0;
    return (matchedSkills(app).length * 100 / required.length).round();
  }

  // ---- Filters and sort ----

  void selectJob(String? jobId) {
    selectedJobId = jobId;
    update();
  }

  void selectStatus(ApplicationStatus? status) {
    selectedStatus = status;
    update();
  }

  void setSort(ApplicantSort value) {
    sort = value;
    update();
  }

  /// Jobs that have at least one application, in the order they were posted.
  List<JobModel> get jobsWithApplicants {
    final ids = applications.map((a) => a.jobId).toSet();
    return jobs.values.where((j) => ids.contains(j.id)).toList();
  }

  int countForJob(String? jobId) => jobId == null
      ? applications.length
      : applications.where((a) => a.jobId == jobId).length;

  int countForStatus(ApplicationStatus? status) => _byJob
      .where((a) => status == null || a.status == status)
      .length;

  Iterable<ApplicationModel> get _byJob => applications.where(
    (a) => selectedJobId == null || a.jobId == selectedJobId,
  );

  /// What the screen shows: filtered by job and status, then sorted.
  List<ApplicationModel> get visible {
    final list = _byJob
        .where((a) => selectedStatus == null || a.status == selectedStatus)
        .toList();

    int newest(ApplicationModel a, ApplicationModel b) =>
        (b.appliedAt?.millisecondsSinceEpoch ?? 0)
            .compareTo(a.appliedAt?.millisecondsSinceEpoch ?? 0);

    list.sort(switch (sort) {
      ApplicantSort.bestMatch => (a, b) {
        final diff = matchPercent(b).compareTo(matchPercent(a));
        return diff != 0 ? diff : newest(a, b);
      },
      ApplicantSort.newest => newest,
      ApplicantSort.oldest => (a, b) => newest(b, a),
      ApplicantSort.name => (a, b) =>
          a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
    });
    return list;
  }

  // ---- Status ----

  /// Opens the "Schedule interview" sheet; on save moves the application to
  /// Interview and sends the job seeker the details.
  Future<void> scheduleInterview(ApplicationModel app) async {
    final plan = await ScheduleInterviewSheet.show(app);
    if (plan == null) return;
    final isReschedule = app.hasInterview;
    try {
      await ApplicationService.scheduleInterview(
        app.id,
        at: plan.at,
        mode: plan.mode,
        place: plan.place,
        note: plan.note,
      );
      app
        ..status = ApplicationStatus.interviewing
        ..interviewAt = plan.at
        ..interviewMode = plan.mode
        ..interviewPlace = plan.place
        ..interviewNote = plan.note
        ..interviewConfirmed = false;
      update();
      Get.snackbar(
        isReschedule ? 'Interview updated' : 'Invite sent',
        '${app.displayName} was notified.',
      );
      NotificationService.send(
        to: app.seekerId,
        type: NotificationType.status,
        applicationId: app.id,
        jobId: app.jobId,
        title: isReschedule ? 'Interview rescheduled' : 'Interview invitation',
        message: '${app.company} invited you to a ${plan.mode.toLowerCase()} interview '
            'for ${app.jobTitle} on ${DateText.full(plan.at)}. Tap to prepare.',
      );
    } catch (e) {
      Get.snackbar('Could not schedule the interview', '$e');
    }
  }

  Future<void> setStatus(ApplicationModel app, ApplicationStatus status) async {
    if (status == ApplicationStatus.interviewing) return scheduleInterview(app);
    try {
      await ApplicationService.setStatus(app.id, status);
      app.status = status;
      update();
      NotificationService.send(
        to: app.seekerId,
        type: NotificationType.status,
        applicationId: app.id,
        jobId: app.jobId,
        title: status == ApplicationStatus.hired ? 'Congratulations!' : 'Application update',
        message: switch (status) {
          ApplicationStatus.interviewing =>
            '${app.company} wants to interview you for ${app.jobTitle}.',
          ApplicationStatus.hired =>
            '${app.company} selected you for ${app.jobTitle}. Tap to see next steps.',
          ApplicationStatus.rejected =>
            'Your application for ${app.jobTitle} at ${app.company} was not selected.',
          ApplicationStatus.applied =>
            'Your application for ${app.jobTitle} is being reviewed again.',
        },
      );
    } catch (e) {
      Get.snackbar('Could not update the application', '$e');
    }
  }
}
