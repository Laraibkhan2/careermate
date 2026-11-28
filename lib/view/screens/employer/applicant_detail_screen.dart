import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../controller/applicants_controller.dart';
import '../cv/cv_viewer_screen.dart';
import '../../../utils/date_text.dart';
import 'applicants_screen.dart' show statusColor;
import '../../../model/application_model.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/open_link.dart';
import '../../components/app_card.dart';
import '../../components/app_page.dart';
import '../../components/dialogs/custom_button.dart';
import '../../components/match_ring.dart';
import '../../components/profile_avatar.dart';
import '../../components/tag_chip.dart';

/// Everything the employer needs about one applicant: name, contact
/// details, skills, the CV and buttons to change the status.
class ApplicantDetailScreen extends StatelessWidget {
  const ApplicantDetailScreen({super.key, required this.app});

  final ApplicationModel app;

  static void open(ApplicationModel app) =>
      Get.to(() => ApplicantDetailScreen(app: app));

  Color get _statusColor => statusColor(app.status);

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ApplicantsController>(
      builder: (c) => AppPage(
        title: 'Applicant',
        bottom: _StatusButtons(app: app, onStatus: (s) => c.setStatus(app, s)),
        children: [
          // ---- Header ----
          Column(
            spacing: 8,
            children: [
              ProfileAvatar(initials: app.initials, size: 80),
              Text(
                app.displayName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (app.seekerHeadline.isNotEmpty)
                Text(
                  app.seekerHeadline,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  app.status.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _statusColor,
                  ),
                ),
              ),
            ],
          ),

          // ---- Application ----
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                const _Title('Applied for'),
                Text(
                  app.jobTitle,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${app.company} · ${app.appliedAgo}',
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),

          // ---- Interview ----
          if (app.hasInterview &&
              (app.status == ApplicationStatus.interviewing ||
                  app.status == ApplicationStatus.hired))
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Row(
                    children: [
                      const Expanded(child: _Title('Interview')),
                      if (app.status == ApplicationStatus.interviewing)
                        TextButton.icon(
                          onPressed: () => c.scheduleInterview(app),
                          icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                          label: const Text('Reschedule'),
                        ),
                    ],
                  ),
                  _InfoLine(Icons.event_rounded, DateText.full(app.interviewAt!)),
                  _InfoLine(Icons.timer_outlined, DateText.countdown(app.interviewAt!)),
                  _InfoLine(Icons.videocam_outlined, app.interviewMode),
                  if (app.interviewPlace.isNotEmpty)
                    _InfoLine(Icons.place_outlined, app.interviewPlace),
                  if (app.interviewNote.isNotEmpty)
                    _InfoLine(Icons.sticky_note_2_outlined, app.interviewNote),
                  Row(
                    spacing: 6,
                    children: [
                      Icon(
                        app.interviewConfirmed
                            ? Icons.check_circle_rounded
                            : Icons.hourglass_empty_rounded,
                        size: 18,
                        color: app.interviewConfirmed ? AppColors.success : AppColors.warning,
                      ),
                      Text(
                        app.interviewConfirmed
                            ? 'Candidate confirmed'
                            : 'Waiting for the candidate to confirm',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: app.interviewConfirmed ? AppColors.success : AppColors.onWarningLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // ---- Match ----
          _MatchCard(
            percent: c.matchPercent(app),
            matched: c.matchedSkills(app),
            missing: c.missingSkills(app),
          ),

          // ---- CV ----
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                const _Title('CV / Resume'),
                if (app.hasCv) ...[
                  Row(
                    spacing: 12,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.description_rounded, color: AppColors.primary),
                      ),
                      Expanded(
                        child: Text(
                          app.cvName.isEmpty ? 'CV' : app.cvName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  CustomButton(
                    text: 'View CV',
                    onPressed: () => CvViewerScreen.open(app.cvId, title: app.cvName),
                  ),
                ] else
                  const Text(
                    'No CV was attached to this application.',
                    style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),

          // ---- Contact ----
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: _Title('Contact details'),
                ),
                _ContactTile(
                  icon: Icons.mail_outline_rounded,
                  label: 'Email',
                  value: app.seekerEmail,
                  onTap: () => OpenLink.email(
                    app.seekerEmail,
                    subject: 'Your application for ${app.jobTitle}',
                  ),
                ),
                _ContactTile(
                  icon: Icons.phone_outlined,
                  label: 'Phone',
                  value: app.seekerPhone,
                  onTap: () => OpenLink.phone(app.seekerPhone),
                ),
                _ContactTile(
                  icon: Icons.location_on_outlined,
                  label: 'City',
                  value: app.seekerLocation,
                ),
                _ContactTile(
                  icon: Icons.link_rounded,
                  label: 'LinkedIn',
                  value: app.seekerLinkedin,
                  onTap: () => OpenLink.web(app.seekerLinkedin),
                ),
                _ContactTile(
                  icon: Icons.public_rounded,
                  label: 'Portfolio',
                  value: app.seekerPortfolio,
                  onTap: () => OpenLink.web(app.seekerPortfolio),
                ),
              ],
            ),
          ),

          // ---- Skills ----
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                const _Title('Skills'),
                if (app.seekerSkills.isEmpty)
                  const Text(
                    'No skills listed.',
                    style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final s in app.seekerSkills) TagChip(label: s)],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }
}

/// One contact row. Hidden when the applicant left it empty.
class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.textSecondary),
      title: Text(
        label,
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
      ),
      trailing: onTap == null
          ? null
          : const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.primary),
    );
  }
}

/// Bottom buttons that move the application to its next status.
class _StatusButtons extends StatelessWidget {
  const _StatusButtons({required this.app, required this.onStatus});

  final ApplicationModel app;
  final ValueChanged<ApplicationStatus> onStatus;

  @override
  Widget build(BuildContext context) {
    final reject = CustomButton(
      text: 'Reject',
      isOutlined: true,
      color: AppColors.error,
      onPressed: () => onStatus(ApplicationStatus.rejected),
    );

    return switch (app.status) {
      ApplicationStatus.applied => Row(
        spacing: 12,
        children: [
          Expanded(flex: 2, child: reject),
          Expanded(
            flex: 3,
            child: CustomButton(
              text: 'Schedule interview',
              onPressed: () => onStatus(ApplicationStatus.interviewing),
            ),
          ),
        ],
      ),
      ApplicationStatus.interviewing => Row(
        spacing: 12,
        children: [
          Expanded(flex: 2, child: reject),
          Expanded(
            flex: 3,
            child: CustomButton(
              text: 'Hire',
              color: AppColors.success,
              onPressed: () => onStatus(ApplicationStatus.hired),
            ),
          ),
        ],
      ),
      ApplicationStatus.hired => const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            Icon(Icons.verified_rounded, color: AppColors.success),
            Text(
              'Hired',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.success),
            ),
          ],
        ),
      ),
      ApplicationStatus.rejected => CustomButton(
        text: 'Reconsider',
        isOutlined: true,
        onPressed: () => onStatus(ApplicationStatus.applied),
      ),
    };
  }
}

/// How well the applicant's skills fit the job they applied for.
class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.percent,
    required this.matched,
    required this.missing,
  });

  final int percent;
  final List<String> matched;
  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    final total = matched.length + missing.length;
    final color = percent >= 70
        ? AppColors.success
        : (percent > 50 ? AppColors.primary : AppColors.warning);
    final label = percent >= 85
        ? 'Strong match'
        : (percent >= 60 ? 'Good match' : 'Low match');

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            spacing: 16,
            children: [
              MatchRing(percent: percent, size: 72, color: color),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      total == 0
                          ? 'This job lists no required skills.'
                          : 'Has ${matched.length} of $total required skills.',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (matched.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final s in matched) TagChip.matched(label: s)],
            ),
          if (missing.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final s in missing) TagChip.missing(label: s)],
            ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
        ),
      ],
    );
  }
}
