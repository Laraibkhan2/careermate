import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../controller/post_job_controller.dart';
import '../../../model/job_model.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/global.dart';
import '../../components/app_page.dart';
import '../../components/dialogs/custom_button.dart';
import '../../components/dialogs/custom_text_field.dart';
import '../../components/screen_header.dart';

class PostJobScreen extends StatelessWidget {
  const PostJobScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PostJobController>(
      init: PostJobController(),
      builder: (c) => AppPage(
        children: [
          const ScreenHeader(
            title: 'Post a job',
            subtitle: 'Fill in the details. Job seekers will see it right away.',
          ),
          JobForm(c: c),
        ],
      ),
    );
  }
}

/// Edit a job that is already posted: the same form, filled in.
/// Returns the updated [JobModel] with Get.back(result: ...).
class EditJobScreen extends StatelessWidget {
  const EditJobScreen({super.key, required this.job});

  final JobModel job;

  static Future<JobModel?> open(JobModel job) async =>
      await Get.to<JobModel>(() => EditJobScreen(job: job));

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PostJobController>(
      init: PostJobController(editing: job),
      global: false,
      builder: (c) => AppPage(
        title: 'Edit job',
        children: [JobForm(c: c)],
      ),
    );
  }
}

/// All the job fields, used by Post Job and Edit Job.
class JobForm extends StatelessWidget {
  const JobForm({super.key, required this.c});

  final PostJobController c;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: c.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          CustomTextField(
            label: 'Job title',
            hint: 'Flutter Developer',
            controller: c.title,
            icon: Icons.work_outline_rounded,
            validator: (v) => Validators.required(v, 'Job title'),
          ),
          CustomTextField(
            label: 'Company',
            hint: 'Pixel Works',
            controller: c.company,
            icon: Icons.business_outlined,
            validator: (v) => Validators.required(v, 'Company'),
          ),
          CustomTextField(
            label: 'Location',
            hint: 'Karachi',
            controller: c.location,
            icon: Icons.place_outlined,
            validator: (v) => Validators.required(v, 'Location'),
          ),
          const Text(
            'Job type',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final t in PostJobController.types)
                ChoiceChip(
                  label: Text(t),
                  selected: c.type == t,
                  onSelected: (_) => c.setType(t),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Remote friendly'),
            value: c.isRemote,
            onChanged: c.setRemote,
          ),
          _SkillsField(c: c),
          CustomTextField(
            label: 'Description',
            hint: 'What will the person work on?',
            controller: c.description,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            maxLines: 5,
            validator: (v) => Validators.required(v, 'Description'),
          ),
          CustomButton(
            text: c.isEditing ? 'Save changes' : 'Post job',
            isLoading: c.isLoading,
            onPressed: c.submit,
          ),
        ],
      ),
    );
  }
}

/// Skills as separate chips: type one and press Enter (or a comma, or +),
/// or tap a suggestion. Tap x on a chip to remove it.
class _SkillsField extends StatelessWidget {
  const _SkillsField({required this.c});

  final PostJobController c;

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) {
    final suggestions = c.skillSuggestions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          'Required skills (${c.skills.length})',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        if (c.skills.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final skill in c.skills)
                InputChip(
                  label: Text(skill),
                  selected: true,
                  showCheckmark: false,
                  onDeleted: () => c.removeSkill(skill),
                  onPressed: () => c.removeSkill(skill),
                ),
            ],
          ),
        TextField(
          controller: c.skillInput,
          onChanged: c.onSkillTyped,
          onSubmitted: (_) => c.addSkill(),
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Type a skill, then press Enter',
            hintStyle: const TextStyle(color: AppColors.textHint),
            filled: true,
            fillColor: AppColors.whiteColour,
            prefixIcon: const Icon(Icons.bolt_outlined, size: 20, color: AppColors.textSecondary),
            suffixIcon: IconButton(
              tooltip: 'Add skill',
              onPressed: () => c.addSkill(),
              icon: const Icon(Icons.add_circle_rounded, color: AppColors.primary),
            ),
            errorText: c.skillsError,
            border: _border(AppColors.border),
            enabledBorder: _border(AppColors.border),
            focusedBorder: _border(AppColors.primary),
            errorBorder: _border(AppColors.error),
            focusedErrorBorder: _border(AppColors.error),
          ),
        ),
        if (suggestions.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final s in suggestions)
                ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 16),
                  label: Text(s),
                  onPressed: () => c.addSkill(s),
                ),
            ],
          ),
      ],
    );
  }
}
