import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../controller/applicants_controller.dart';
import '../../../model/application_model.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/date_text.dart';
import '../../components/app_card.dart';
import '../../components/app_page.dart';
import '../../components/empty_state.dart';
import '../../components/loading_view.dart';
import '../../components/match_ring.dart';
import '../../components/screen_header.dart';
import 'applicant_detail_screen.dart';

class ApplicantsScreen extends StatelessWidget {
  const ApplicantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ApplicantsController>(
      init: ApplicantsController(), // reloads every time this tab opens
      builder: (c) {
        final visible = c.visible;
        return AppPage(
          onRefresh: () => c.load(showLoading: false),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ScreenHeader(
                    title: 'Applicants',
                    subtitle: c.isLoading
                        ? 'Loading applications...'
                        : '${visible.length} of ${c.applications.length} shown',
                  ),
                ),
                _SortButton(controller: c),
              ],
            ),
            if (c.isLoading)
              const LoadingView()
            else if (c.applications.isEmpty)
              const EmptyState(
                icon: Icons.people_outline_rounded,
                title: 'No applicants yet',
                message: 'When job seekers apply, they will show up here.',
              )
            else ...[
              _JobFilter(controller: c),
              _StatusFilter(controller: c),
              if (visible.isEmpty)
                const EmptyState(
                  icon: Icons.filter_alt_off_outlined,
                  title: 'Nobody here',
                  message: 'No applicant matches these filters.',
                )
              else
                for (final app in visible)
                  _ApplicantCard(
                    app: app,
                    percent: c.matchPercent(app),
                    showJob: c.selectedJobId == null,
                    onStatus: (status) => c.setStatus(app, status),
                  ),
            ],
          ],
        );
      },
    );
  }
}

// ---- Filters ----

/// Horizontal chips: "All jobs" and one chip per job with its count.
class _JobFilter extends StatelessWidget {
  const _JobFilter({required this.controller});

  final ApplicantsController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          ChoiceChip(
            label: Text('All jobs (${c.countForJob(null)})'),
            selected: c.selectedJobId == null,
            onSelected: (_) => c.selectJob(null),
          ),
          for (final job in c.jobsWithApplicants)
            ChoiceChip(
              label: Text('${job.title} (${c.countForJob(job.id)})'),
              selected: c.selectedJobId == job.id,
              onSelected: (_) => c.selectJob(job.id),
            ),
        ],
      ),
    );
  }
}

/// All / Applied / Interview / Rejected with counts for the selected job.
class _StatusFilter extends StatelessWidget {
  const _StatusFilter({required this.controller});

  final ApplicantsController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          FilterChip(
            label: Text('All (${c.countForStatus(null)})'),
            selected: c.selectedStatus == null,
            onSelected: (_) => c.selectStatus(null),
          ),
          for (final status in ApplicationStatus.values)
            FilterChip(
              label: Text('${status.label} (${c.countForStatus(status)})'),
              selected: c.selectedStatus == status,
              onSelected: (_) => c.selectStatus(status),
            ),
        ],
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.controller});

  final ApplicantsController controller;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<ApplicantSort>(
      tooltip: 'Sort',
      initialValue: controller.sort,
      onSelected: controller.setSort,
      itemBuilder: (_) => [
        for (final s in ApplicantSort.values)
          CheckedPopupMenuItem(
            value: s,
            checked: s == controller.sort,
            child: Text(s.label),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.whiteColour,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            const Icon(Icons.sort_rounded, size: 18, color: AppColors.primary),
            Text(
              controller.sort.label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Card ----

Color statusColor(ApplicationStatus status) => switch (status) {
  ApplicationStatus.applied => AppColors.primary,
  ApplicationStatus.interviewing => AppColors.warning,
  ApplicationStatus.hired => AppColors.success,
  ApplicationStatus.rejected => AppColors.error,
};

Color matchColor(int percent) {
  if (percent >= 70) return AppColors.success;
  if (percent > 50) return AppColors.primary;
  return AppColors.warning;
}

class _ApplicantCard extends StatelessWidget {
  const _ApplicantCard({
    required this.app,
    required this.percent,
    required this.showJob,
    required this.onStatus,
  });

  final ApplicationModel app;
  final int percent;
  final bool showJob;
  final ValueChanged<ApplicationStatus> onStatus;

  Color get _statusColor => statusColor(app.status);

  Widget _action(
    String text,
    ApplicationStatus status, {
    bool danger = false,
    IconData? icon,
  }) {
    final style = danger ? TextButton.styleFrom(foregroundColor: AppColors.error) : null;
    if (icon != null) {
      return TextButton.icon(
        style: style,
        onPressed: () => onStatus(status),
        icon: Icon(icon, size: 18),
        label: Text(text),
      );
    }
    return TextButton(style: style, onPressed: () => onStatus(status), child: Text(text));
  }

  @override
  Widget build(BuildContext context) {
    final actions = switch (app.status) {
      ApplicationStatus.applied => [
        _action('Reject', ApplicationStatus.rejected, danger: true),
        _action('Interview', ApplicationStatus.interviewing, icon: Icons.event_rounded),
      ],
      ApplicationStatus.interviewing => [
        _action('Reject', ApplicationStatus.rejected, danger: true),
        _action('Hire', ApplicationStatus.hired),
      ],
      ApplicationStatus.hired => <Widget>[],
      ApplicationStatus.rejected => [
        _action('Reconsider', ApplicationStatus.applied),
      ],
    };

    return AppCard(
      onTap: () => ApplicantDetailScreen.open(app),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            spacing: 12,
            children: [
              MatchRing(percent: percent, size: 52, color: matchColor(percent)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      app.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      app.seekerHeadline.isNotEmpty ? app.seekerHeadline : app.seekerEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Text(
                app.status.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _statusColor,
                ),
              ),
            ],
          ),
          Text(
            showJob
                ? 'Applied for ${app.jobTitle} · ${app.appliedAgo}'
                : 'Applied ${app.appliedAgo}',
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
          if (app.status == ApplicationStatus.interviewing && app.interviewAt != null)
            Row(
              spacing: 6,
              children: [
                const Icon(Icons.event_rounded, size: 16, color: AppColors.warning),
                Expanded(
                  child: Text(
                    '${DateText.full(app.interviewAt!)} · ${app.interviewMode}'
                    '${app.interviewConfirmed ? ' · confirmed' : ' · not confirmed yet'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
          Row(
            spacing: 6,
            children: [
              Icon(
                app.hasCv ? Icons.description_rounded : Icons.description_outlined,
                size: 16,
                color: app.hasCv ? AppColors.success : AppColors.textHint,
              ),
              Text(
                app.hasCv ? 'CV attached' : 'No CV',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: app.hasCv ? AppColors.success : AppColors.textHint,
                ),
              ),
              if (app.seekerLocation.isNotEmpty)
                Expanded(
                  child: Text(
                    '· ${app.seekerLocation}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              TextButton(
                onPressed: () => ApplicantDetailScreen.open(app),
                child: const Text('Details & CV'),
              ),
              Wrap(spacing: 4, children: actions),
            ],
          ),
        ],
      ),
    );
  }
}
