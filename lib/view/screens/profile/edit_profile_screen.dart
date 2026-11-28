import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../controller/edit_profile_controller.dart';
import '../../../controller/user_controller.dart';
import '../../../services/auth_service.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/global.dart';
import '../../components/app_page.dart';
import '../../components/cv_card.dart';
import '../../components/dialogs/custom_button.dart';
import '../../components/dialogs/custom_text_field.dart';
import '../../components/profile_avatar.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<EditProfileController>(
      init: EditProfileController(),
      builder: (c) => AppPage(
        title: 'Edit profile',
        bottom: CustomButton(
          text: 'Save changes',
          isLoading: c.isLoading,
          onPressed: c.submit,
        ),
        children: [
          Center(
            child: ProfileAvatar(
              initials: Get.find<UserController>().initials,
              size: 88,
            ),
          ),
          const _Section('Your CV'),
          const CvCard(),
          const _Section('Personal details'),
          Form(
            key: c.formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                CustomTextField(
                  label: 'Full name *',
                  hint: 'Your name',
                  controller: c.name,
                  icon: Icons.person_outline_rounded,
                  keyboardType: TextInputType.name,
                  validator: (value) => Validators.required(value, 'Name'),
                ),
                _ReadOnlyField(label: 'Email', value: c.user.email),
                CustomTextField(
                  label: 'Phone number *',
                  hint: '+92 300 1234567',
                  controller: c.phone,
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                ),
                CustomTextField(
                  label: 'City *',
                  hint: 'e.g. Karachi',
                  controller: c.location,
                  icon: Icons.location_on_outlined,
                  keyboardType: TextInputType.streetAddress,
                  validator: (value) => Validators.required(value, 'City'),
                ),
                CustomTextField(
                  label: 'Headline *',
                  hint: 'e.g. Junior Flutter developer',
                  controller: c.headline,
                  icon: Icons.work_outline_rounded,
                  validator: (value) => Validators.required(value, 'Headline'),
                ),
                CustomTextField(
                  label: 'LinkedIn profile',
                  hint: 'linkedin.com/in/your-name',
                  controller: c.linkedin,
                  icon: Icons.link_rounded,
                  keyboardType: TextInputType.url,
                  validator: Validators.linkedin,
                ),
                CustomTextField(
                  label: 'Portfolio / GitHub (optional)',
                  hint: 'github.com/your-name',
                  controller: c.portfolio,
                  icon: Icons.public_rounded,
                  keyboardType: TextInputType.url,
                  validator: Validators.optionalUrl,
                ),
                if (AuthService.hasPassword) ...[
                const _Section('Security'),
                CustomTextField(
                  label: 'New password',
                  hint: 'Leave empty to keep your password',
                  controller: c.newPassword,
                  icon: Icons.lock_outline_rounded,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  validator: (value) =>
                      (value == null || value.isEmpty) ? null : Validators.password(value),
                  onSubmitted: (_) => c.submit(),
                ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }
}

/// Shows a value the user cannot change here (the sign-in email).
class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.border.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            spacing: 12,
            children: [
              const Icon(Icons.mail_outline_rounded, size: 20, color: AppColors.textSecondary),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
