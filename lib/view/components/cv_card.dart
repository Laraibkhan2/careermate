import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/user_controller.dart';
import '../../utils/app_colors.dart';
import '../screens/cv/cv_viewer_screen.dart';
import 'app_card.dart';

/// The job seeker's CV: upload, replace, view or remove it.
class CvCard extends StatelessWidget {
  const CvCard({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<UserController>(
      builder: (user) {
        final d = user.details;
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                spacing: 12,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: user.hasCv ? AppColors.successLight : AppColors.warningLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      user.hasCv ? Icons.description_rounded : Icons.upload_file_rounded,
                      color: user.hasCv ? AppColors.onSuccessLight : AppColors.onWarningLight,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        const Text(
                          'CV / Resume',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          user.hasCv
                              ? d.cvName
                              : 'Required to apply. PDF only, max 5 MB.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (user.isUploadingCv)
                const Row(
                  spacing: 12,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    Text('Uploading...', style: TextStyle(color: AppColors.textSecondary)),
                  ],
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: user.pickAndUploadCv,
                      icon: const Icon(Icons.upload_rounded, size: 18),
                      label: Text(user.hasCv ? 'Replace' : 'Upload CV'),
                    ),
                    if (user.hasCv) ...[
                      TextButton.icon(
                        onPressed: () => CvViewerScreen.open(d.cvId, title: d.cvName),
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: const Text('View'),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: AppColors.error),
                        onPressed: () => _confirmRemove(user),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: const Text('Remove'),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  void _confirmRemove(UserController user) {
    Get.dialog(
      AlertDialog(
        title: const Text('Remove CV?'),
        content: const Text(
          'You will need a CV to apply for jobs. Applications you already sent keep their CV.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () {
              Get.back();
              user.removeCv();
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}
