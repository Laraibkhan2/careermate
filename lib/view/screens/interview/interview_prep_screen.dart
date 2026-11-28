import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../controller/jobs_controller.dart';
import '../../../controller/user_controller.dart';
import '../../../model/application_model.dart';
import '../../../model/interview_guide.dart';
import '../../../services/local_storage/app_prefs.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/date_text.dart';
import '../../../utils/open_link.dart';
import '../../components/app_card.dart';
import '../../components/app_page.dart';
import '../../components/dialogs/custom_button.dart';
import '../../components/gradient_card.dart';
import '../../components/match_ring.dart';
import '../../components/tag_chip.dart';
import '../cv/cv_viewer_screen.dart';

/// What a job seeker sees after an employer invites them to an interview:
/// the meeting details, "I'll attend", how ready they are, and preparation
/// made for this exact job (skill questions, role questions, HR questions,
/// questions to ask and a checklist that is saved on the phone).
class InterviewPrepScreen extends StatefulWidget {
  const InterviewPrepScreen({super.key, required this.app});

  final ApplicationModel app;

  static void open(ApplicationModel app) =>
      Get.to(() => InterviewPrepScreen(app: app));

  @override
  State<InterviewPrepScreen> createState() => _InterviewPrepScreenState();
}

class _InterviewPrepScreenState extends State<InterviewPrepScreen> {
  final _done = <String>{};

  ApplicationModel get app => widget.app;

  @override
  void initState() {
    super.initState();
    AppPrefs.checklist(app.id).then((ids) {
      if (!mounted) return;
      setState(() => _done.addAll(ids));
    });
  }

  void _toggle(String id, bool value) {
    setState(() => value ? _done.add(id) : _done.remove(id));
    AppPrefs.setChecklist(app.id, _done.toList());
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<JobsController>(
      builder: (jobs) {
        final user = Get.find<UserController>();
        final job = jobs.jobById(app.jobId);
        final required = job?.requiredSkills ?? const <String>[];
        final matched = job == null ? const <String>[] : jobs.matchedSkills(job);
        final missing = job == null ? const <String>[] : jobs.missingSkills(job);
        final percent = job == null ? 0 : jobs.matchPercent(job);
        final stages = InterviewGuide.checklist(app, hasCv: user.hasCv);
        final total = stages.fold<int>(0, (n, s) => n + s.items.length);
        final ticked = stages
            .expand((s) => s.items)
            .where((i) => _done.contains(i.id) || (i.id == 'confirm' && app.interviewConfirmed))
            .length;

        if (app.status == ApplicationStatus.hired) {
          return _HiredView(app: app);
        }

        return AppPage(
          title: 'Interview',
          bottom: app.interviewConfirmed
              ? null
              : CustomButton(
                  text: "I'll attend",
                  onPressed: () => jobs.confirmInterview(app),
                ),
          children: [
            _DetailsCard(app: app),
            if (app.interviewNote.isNotEmpty)
              AppCard(
                color: AppColors.warningLight,
                borderColor: AppColors.warning,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    const Icon(Icons.sticky_note_2_outlined, color: AppColors.onWarningLight),
                    Expanded(
                      child: Text(
                        'Note from ${app.company}: ${app.interviewNote}',
                        style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.onWarningLight),
                      ),
                    ),
                  ],
                ),
              ),

            // ---- Readiness ----
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Row(
                    spacing: 16,
                    children: [
                      MatchRing(
                        percent: percent,
                        size: 72,
                        color: percent >= 70 ? AppColors.success : AppColors.primary,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            const _Title('Your readiness'),
                            Text(
                              required.isEmpty
                                  ? 'This job lists no required skills.'
                                  : 'You have ${matched.length} of ${required.length} skills. '
                                      'Checklist: $ticked of $total done.',
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : ticked / total,
                      minHeight: 8,
                      color: AppColors.success,
                      backgroundColor: AppColors.border,
                    ),
                  ),
                ],
              ),
            ),

            // ---- Checklist ----
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: _Title('Preparation checklist'),
                  ),
                  for (final stage in stages) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Text(
                        stage.title.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    for (final item in stage.items)
                      CheckboxListTile(
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: item.id == 'confirm'
                            ? app.interviewConfirmed
                            : _done.contains(item.id),
                        onChanged: item.id == 'confirm'
                            ? null
                            : (v) => _toggle(item.id, v ?? false),
                        title: Text(item.text, style: const TextStyle(fontSize: 14)),
                      ),
                  ],
                ],
              ),
            ),

            // ---- Skill questions ----
            if (required.isNotEmpty)
              _Section(
                title: 'Technical questions for this job',
                subtitle: 'Based on the ${required.length} skills ${app.company} asked for.',
                children: [
                  for (final skill in required)
                    _SkillBlock(skill: skill, isMissing: missing.contains(skill)),
                ],
              ),

            // ---- Role questions ----
            _Section(
              title: 'Questions for a ${app.jobTitle} role',
              children: [
                for (final q in InterviewGuide.roleQuestions(app.jobTitle)) _QuestionTile(q),
              ],
            ),

            // ---- HR ----
            _Section(
              title: 'Common HR questions',
              children: [for (final q in InterviewGuide.hrQuestions) _QuestionTile(q)],
            ),

            // ---- Ask them ----
            _Section(
              title: 'Questions you can ask them',
              children: [
                for (final q in InterviewGuide.askThem)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        const Icon(Icons.help_outline_rounded, size: 18, color: AppColors.primary),
                        Expanded(child: Text(q, style: const TextStyle(fontSize: 14))),
                      ],
                    ),
                  ),
              ],
            ),

            if (user.hasCv)
              CustomButton(
                text: 'Review my CV',
                isOutlined: true,
                onPressed: () =>
                    CvViewerScreen.open(user.details.cvId, title: user.details.cvName),
              ),
          ],
        );
      },
    );
  }
}

// ---- Parts ----

/// Gradient card: company, role, date, countdown, type and place.
class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.app});

  final ApplicationModel app;

  IconData get _modeIcon => switch (app.interviewMode.toLowerCase()) {
    'online' => Icons.videocam_outlined,
    'phone' => Icons.phone_outlined,
    _ => Icons.apartment_rounded,
  };

  bool get _placeIsLink => app.interviewPlace.startsWith('http');

  @override
  Widget build(BuildContext context) {
    final at = app.interviewAt;
    const white = TextStyle(color: AppColors.onPrimary);

    return GradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Text(
            app.interviewConfirmed ? 'INTERVIEW CONFIRMED' : 'YOU ARE INVITED TO AN INTERVIEW',
            style: white.copyWith(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.8),
          ),
          Text(
            app.jobTitle,
            style: white.copyWith(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          Text(app.company, style: white.copyWith(fontSize: 14)),
          const Divider(color: Colors.white24, height: 8),
          if (at != null) ...[
            _Line(Icons.event_rounded, DateText.full(at)),
            _Line(Icons.timer_outlined, 'Starts ${DateText.countdown(at)}'),
          ],
          if (app.interviewMode.isNotEmpty) _Line(_modeIcon, app.interviewMode),
          if (app.interviewPlace.isNotEmpty)
            InkWell(
              onTap: () {
                if (_placeIsLink) {
                  OpenLink.web(app.interviewPlace);
                } else if (app.interviewMode.toLowerCase() == 'phone') {
                  OpenLink.phone(app.interviewPlace);
                } else {
                  OpenLink.web(
                    'https://www.google.com/maps/search/?api=1&query='
                    '${Uri.encodeComponent(app.interviewPlace)}',
                  );
                }
              },
              child: _Line(
                _placeIsLink ? Icons.link_rounded : Icons.place_outlined,
                app.interviewPlace,
                trailing: Icons.open_in_new_rounded,
              ),
            ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text, {this.trailing});

  final IconData icon;
  final String text;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        Icon(icon, size: 18, color: AppColors.onPrimary),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, color: AppColors.onPrimary),
          ),
        ),
        if (trailing != null) Icon(trailing, size: 16, color: AppColors.onPrimary),
      ],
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
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.subtitle});

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          _Title(title),
          if (subtitle != null)
            Text(subtitle!, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          ...children,
        ],
      ),
    );
  }
}

/// One required skill: its questions, or a learning tip if it is missing.
class _SkillBlock extends StatelessWidget {
  const _SkillBlock({required this.skill, required this.isMissing});

  final String skill;
  final bool isMissing;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        title: Row(
          spacing: 8,
          children: [
            isMissing ? TagChip.missing(label: skill) : TagChip.matched(label: skill),
            Text(
              isMissing ? 'learn first' : '3 questions',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        children: [
          if (isMissing)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                InterviewGuide.learnTip(skill),
                style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.onWarningLight),
              ),
            ),
          for (final (i, q) in InterviewGuide.questionsFor(skill).indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.w600)),
                  Expanded(child: Text(q, style: const TextStyle(fontSize: 14, height: 1.35))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _QuestionTile extends StatelessWidget {
  const _QuestionTile(this.q);

  final PrepQuestion q;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            q.question,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          Text(
            'Tip: ${q.tip}',
            style: const TextStyle(fontSize: 13, height: 1.35, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Shown when the employer picked "Hire".
class _HiredView extends StatelessWidget {
  const _HiredView({required this.app});

  final ApplicationModel app;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Offer',
      children: [
        GradientCard(
          child: Column(
            spacing: 12,
            children: [
              const Icon(Icons.celebration_rounded, size: 56, color: AppColors.onPrimary),
              const Text(
                'Congratulations!',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.onPrimary),
              ),
              Text(
                '${app.company} selected you for ${app.jobTitle}.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: AppColors.onPrimary),
              ),
            ],
          ),
        ),
        const AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              _Title('Next steps'),
              Text('1. Wait for the offer letter by email and read it carefully.\n'
                  '2. Check salary, start date, working hours and probation.\n'
                  '3. Reply politely within the time they give you.\n'
                  '4. Keep your documents ready: CNIC, degree, experience letters.',
                  style: TextStyle(fontSize: 14, height: 1.5)),
            ],
          ),
        ),
      ],
    );
  }
}
