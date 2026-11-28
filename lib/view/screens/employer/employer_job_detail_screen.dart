import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../controller/applicants_controller.dart';
import '../../../controller/employer_jobs_controller.dart';
import '../../../controller/main_controller.dart';
import '../../../model/job_model.dart';
import '../../../utils/app_colors.dart';
import '../../components/app_card.dart';
import '../../components/app_page.dart';
import '../../components/company_logo.dart';
import '../../components/dialogs/custom_button.dart';
import '../../components/tag_chip.dart';
import 'post_job_screen.dart';

/// Employer's view of one of their jobs: every detail, how many people
/// applied, and Edit / Delete / View applicants.
class EmployerJobDetailScreen extends StatelessWidget {
  const EmployerJobDetailScreen({super.key, required this.job});

  final JobModel job;

  static void open(JobModel job) => Get.to(() => EmployerJobDetailScreen(job: job));

  Future<void> _edit(EmployerJobsController c, JobModel current) async {
    final updated = await EditJobScreen.open(current);
    if (updated != null) c.replace(updated);
  }

  void _viewApplicants(JobModel current) {
    ApplicantsController.openWithJobId = current.id;
    Get.back();
    Get.find<MainController>().setIndex(2); // Applicants tab
  }

  void _confirmDelete(EmployerJobsController c, JobModel current) {
    Get.dialog(
      AlertDialog(
        title: const Text('Delete job?'),
        content: Text('"${current.title}" will be removed for everyone.'),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () async {
              Get.back(); // dialog
              await c.delete(current);
              Get.back(); // this screen
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<EmployerJobsController>(
      builder: (c) {
        final current = c.latest(job);
        final applicants = c.applicantsOf(current);

        return AppPage(
          title: 'Job details',
          actions: [
            IconButton(
              tooltip: 'Edit job',
              onPressed: () => _edit(c, current),
              icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
            ),
            IconButton(
              tooltip: 'Delete job',
              onPressed: () => _confirmDelete(c, current),
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
            ),
          ],
          bottom: Row(
            spacing: 12,
            children: [
              Expanded(
                flex: 2,
                child: CustomButton(
                  text: 'Edit',
                  isOutlined: true,
                  onPressed: () => _edit(c, current),
                ),
              ),
              Expanded(
                flex: 3,
                child: CustomButton(
                  text: 'View applicants ($applicants)',
                  onPressed: () => _viewApplicants(current),
                ),
              ),
            ],
          ),
          children: [
            Row(
              spacing: 14,
              children: [
                CompanyLogo(company: current.company, size: 56),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current.title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${current.company} · ${current.location}',
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                TagChip(label: current.type, background: AppColors.border),
                if (current.isRemote)
                  const TagChip(label: 'Remote', background: AppColors.border),
                TagChip(label: 'Posted ${current.postedAgo}', background: AppColors.border),
              ],
            ),
            AppCard(
              onTap: () => _viewApplicants(current),
              child: Row(
                spacing: 14,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.people_alt_outlined, color: AppColors.primary),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          applicants == 1 ? '1 applicant' : '$applicants applicants',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Text(
                          'Tap to see them, best match first',
                          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                ],
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  _Title('Required skills (${current.requiredSkills.length})'),
                  if (current.requiredSkills.isEmpty)
                    const Text(
                      'No skills listed. Edit the job to add some, so seekers get a match score.',
                      style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final s in current.requiredSkills) TagChip(label: s)],
                    ),
                ],
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  const _Title('About the role'),
                  Text(
                    current.description,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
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
