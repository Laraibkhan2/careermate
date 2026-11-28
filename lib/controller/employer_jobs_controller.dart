import 'package:get/get.dart';

import '../model/job_model.dart';
import '../services/application_service.dart';
import '../services/job_service.dart';

/// The jobs posted by the signed-in employer.
class EmployerJobsController extends GetxController {
  final jobs = <JobModel>[];
  bool isLoading = true;

  /// How many people applied to each job (job id -> count).
  final applicantCounts = <String, int>{};

  int applicantsOf(JobModel job) => applicantCounts[job.id] ?? 0;

  /// The newest copy of a job (after an edit), or [job] itself.
  JobModel latest(JobModel job) =>
      jobs.where((j) => j.id == job.id).firstOrNull ?? job;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading = true;
    update();
    try {
      final fetched = await JobService.fetchMyJobs();
      jobs
        ..clear()
        ..addAll(fetched);
      try {
        final apps = await ApplicationService.fetchForEmployer();
        applicantCounts.clear();
        for (final app in apps) {
          applicantCounts[app.jobId] = (applicantCounts[app.jobId] ?? 0) + 1;
        }
      } catch (_) {
        // Counts are extra; the jobs still show without them.
      }
    } catch (e) {
      Get.snackbar('Could not load your jobs', '$e');
    } finally {
      isLoading = false;
      update();
    }
  }

  /// Puts the edited version of a job in the list.
  void replace(JobModel updated) {
    final i = jobs.indexWhere((j) => j.id == updated.id);
    if (i >= 0) jobs[i] = updated;
    update();
  }

  Future<void> delete(JobModel job) async {
    try {
      await JobService.deleteJob(job.id);
      jobs.remove(job);
      update();
    } catch (e) {
      Get.snackbar('Could not delete the job', '$e');
    }
  }
}