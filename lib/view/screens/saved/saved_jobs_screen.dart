import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../controller/jobs_controller.dart';
import '../../../controller/saved_jobs_controller.dart';
import '../../../model/job_model.dart';
import '../../../utils/app_colors.dart';
import '../../components/app_page.dart';
import '../../components/empty_state.dart';
import '../../components/job_card.dart';
import '../../components/screen_header.dart';
import '../interview/interview_prep_screen.dart';
import '../../../utils/date_text.dart';

class SavedJobsScreen extends StatelessWidget {
  const SavedJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SavedJobsController>(
      init: SavedJobsController(),
      builder: (c) => GetBuilder<JobsController>(
        builder: (jobs) {
          final list = jobs.jobsWithStatus(c.tab);

          return AppPage(
            children: [
              const ScreenHeader(
                title: 'My jobs',
                subtitle: 'Track every job you saved or applied to.',
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 8,
                  children: [
                    for (final status in JobStatus.values)
                      ChoiceChip(
                        label: Text('${status.label} (${jobs.countWithStatus(status)})'),
                        selected: c.tab == status,
                        onSelected: (_) => c.setTab(status),
                      ),
                  ],
                ),
              ),
              if (list.isEmpty)
                EmptyState(
                  icon: Icons.bookmark_border_rounded,
                  title: 'Nothing here yet',
                  message: 'Jobs you mark as ${c.tab.label.toLowerCase()} show up here.',
                )
              else
                for (final job in list)
                  JobCard(
                    job: job,
                    matchPercent: jobs.matchPercent(job),
                    footer: _JobActions(job: job, status: c.tab, jobs: jobs),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _JobActions extends StatelessWidget {
  const _JobActions({required this.job, required this.status, required this.jobs});

  final JobModel job;
  final JobStatus status;
  final JobsController jobs;

  @override
  Widget build(BuildContext context) {
    final app = jobs.applicationFor(job);

    // Interview invitation: date + button to the preparation screen.
    if ((status == JobStatus.interviewing || status == JobStatus.hired) && app != null) {
      final hired = status == JobStatus.hired;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          if (!hired && app.interviewAt != null)
            Text(
              'Interview: ${DateText.full(app.interviewAt!)} · ${app.interviewMode}'
              '${app.interviewConfirmed ? '' : ' · please confirm'}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: app.interviewConfirmed ? AppColors.textPrimary : AppColors.onWarningLight,
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              onPressed: () => InterviewPrepScreen.open(app),
              icon: Icon(hired ? Icons.celebration_rounded : Icons.school_outlined, size: 18),
              label: Text(hired ? 'See next steps' : 'Prepare for interview'),
            ),
          ),
        ],
      );
    }

    // Applied / archived are set by the employer, not by the user.
    if (status != JobStatus.saved) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      spacing: 4,
      children: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          onPressed: () => jobs.removeTracking(job),
          child: const Text('Remove'),
        ),
        TextButton(
          onPressed: jobs.canApply(job) ? () => jobs.apply(job) : null,
          child: Text(
            jobs.canApply(job) ? status.actionLabel : 'Match too low',
          ),
        ),
      ],
    );
  }
}
