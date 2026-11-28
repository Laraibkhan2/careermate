import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/auth_service.dart';
import '../services/user_service.dart';
import 'auth_form_controller.dart';
import 'user_controller.dart';

class EditProfileController extends AuthFormController {
  final name = TextEditingController();
  final phone = TextEditingController();
  final location = TextEditingController();
  final headline = TextEditingController();
  final linkedin = TextEditingController();
  final portfolio = TextEditingController();
  final newPassword = TextEditingController();

  UserController get user => Get.find<UserController>();

  @override
  void onInit() {
    super.onInit();
    final d = user.details;
    name.text = user.hasName ? user.name : '';
    phone.text = d.phone;
    location.text = d.location;
    headline.text = d.headline;
    linkedin.text = d.linkedin;
    portfolio.text = d.portfolio;
  }

  /// Adds https:// when the user typed only "linkedin.com/in/...".
  static String _withScheme(String value) {
    final v = value.trim();
    if (v.isEmpty || v.startsWith('http://') || v.startsWith('https://')) return v;
    return 'https://$v';
  }

  @override
  Future<void> onSubmit() async {
    await user.saveProfile(
      name: name.text.trim(),
      newDetails: SeekerDetails(
        phone: phone.text.trim(),
        location: location.text.trim(),
        headline: headline.text.trim(),
        linkedin: _withScheme(linkedin.text),
        portfolio: _withScheme(portfolio.text),
      ),
    );
    final password = newPassword.text;
    if (password.isNotEmpty) await AuthService.updatePassword(password);
    Get.back();
    Get.snackbar(
      'Saved',
      password.isEmpty ? 'Your profile was updated.' : 'Profile and password updated.',
    );
  }

  @override
  void onClose() {
    for (final c in [name, phone, location, headline, linkedin, portfolio, newPassword]) {
      c.dispose();
    }
    super.onClose();
  }
}
