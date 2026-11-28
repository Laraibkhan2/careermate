import 'package:get/get.dart';

import '../model/user_role.dart';
import '../services/auth_service.dart';
import '../services/cv_service.dart';
import '../services/local_storage/app_prefs.dart';
import '../services/push_service.dart';
import '../services/user_service.dart';
import '../view/screens/auth/login_screen.dart';
import '../view/screens/employer/employer_main_screen.dart';
import '../view/screens/main/main_screen.dart';
import '../view/screens/role/role_selection_screen.dart';
import '../view/screens/skills/add_skills_screen.dart';
import 'jobs_controller.dart';
import 'main_controller.dart';
import 'notifications_controller.dart';

/// One line of the "complete your profile" checklist.
class ProfileStep {
  const ProfileStep(this.label, this.done);

  final String label;
  final bool done;
}

/// The signed-in user: name, email, role, skills, contact details, CV and
/// settings.
class UserController extends GetxController {
  static const _defaultName = 'Your name';

  final skills = <String>[];
  String? _name;
  bool pushEnabled = true;

  /// Phone, city, LinkedIn, CV and the other details from "Edit profile".
  SeekerDetails details = const SeekerDetails();

  /// True while a CV is being uploaded.
  bool isUploadingCv = false;

  /// null until the user picks a role (first sign-in).
  UserRole? role;

  /// True once the user has finished the skills step (saved in Firestore),
  /// so it is only asked once, right after the account is created.
  bool skillsDone = false;

  bool get isEmployer => role == UserRole.employer;

  String get name {
    final value = (_name ?? AuthService.currentUser?.displayName)?.trim();
    return (value == null || value.isEmpty) ? _defaultName : value;
  }

  bool get hasName => name != _defaultName;

  String get firstName => name.split(' ').first;

  String get email => AuthService.currentUser?.email ?? 'you@email.com';

  String get initials {
    final parts = name.split(' ').where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  bool get hasCv => details.hasCv;

  /// Everything a complete job-seeker profile needs. Portfolio is optional
  /// and therefore not part of it.
  List<ProfileStep> get profileSteps => [
    ProfileStep('Full name', hasName),
    ProfileStep('Email', AuthService.currentUser?.email != null),
    ProfileStep('Phone number', details.phone.isNotEmpty),
    ProfileStep('City', details.location.isNotEmpty),
    ProfileStep('Headline', details.headline.isNotEmpty),
    ProfileStep('LinkedIn profile', details.linkedin.isNotEmpty),
    ProfileStep('Skills', skills.isNotEmpty),
    ProfileStep('CV', hasCv),
  ];

  /// Steps that are still missing, e.g. ["Phone number", "CV"].
  List<String> get missingSteps =>
      [for (final step in profileSteps) if (!step.done) step.label];

  /// How complete the profile is, as a whole percent.
  int get completion {
    final steps = profileSteps;
    final done = steps.where((step) => step.done).length;
    return (done * 100 / steps.length).round();
  }

  /// Saves the skills in the app and in Firestore.
  Future<void> setSkills(List<String> value) async {
    skills
      ..clear()
      ..addAll(value);
    skillsDone = true;
    update();
    Get.find<JobsController>().update();

    final user = AuthService.currentUser;
    if (user == null) return;
    try {
      await UserService.saveSkills(user.uid, value);
    } catch (e) {
      Get.snackbar('Skills not saved', '$e');
    }
  }

  /// Saves name and contact details (Edit profile) in the app and Firestore.
  Future<void> saveProfile({
    required String name,
    required SeekerDetails newDetails,
  }) async {
    final user = AuthService.currentUser;
    if (user == null) return;
    // Keep the CV that is already uploaded.
    details = newDetails.copyWith(cvId: details.cvId, cvName: details.cvName);
    await updateName(name);
    await UserService.saveDetails(user.uid, name: this.name, details: details);
    update();
  }

  /// Lets the user pick a CV and uploads it. Returns true when it worked.
  Future<bool> pickAndUploadCv() async {
    final user = AuthService.currentUser;
    if (user == null || isUploadingCv) return false;
    try {
      final file = await CvService.pick();
      if (file == null) return false; // picker closed

      isUploadingCv = true;
      update();
      final cv = await CvService.upload(file);
      await UserService.saveCv(user.uid, id: cv.id, name: cv.name);
      details = details.copyWith(cvId: cv.id, cvName: cv.name);
      Get.snackbar('CV uploaded', cv.name);
      return true;
    } on CvException catch (e) {
      Get.snackbar('CV not uploaded', e.message);
      return false;
    } catch (e) {
      Get.snackbar('CV not uploaded', '$e');
      return false;
    } finally {
      isUploadingCv = false;
      update();
    }
  }

  /// Removes the CV from the profile. Applications already sent keep it.
  Future<void> removeCv() async {
    final user = AuthService.currentUser;
    if (user == null) return;
    try {
      await UserService.saveCv(user.uid, id: '', name: '');
      details = details.copyWith(cvId: '', cvName: '');
      update();
    } catch (e) {
      Get.snackbar('CV not removed', '$e');
    }
  }

  Future<void> updateName(String value) async {
    _name = value.trim();
    update();
    try {
      await AuthService.updateName(_name!);
    } catch (e) {
      Get.snackbar('Name not synced', '$e');
    }
  }

  /// Turns phone notifications on (saves this phone's token) or off.
  Future<void> togglePush(bool value) async {
    pushEnabled = value;
    update();
    await AppPrefs.setPushEnabled(value);
    if (value) {
      await PushService.saveToken();
    } else {
      await PushService.removeToken();
    }
  }

  // ---- Role and first screen after sign-in ----

  /// Call this right after any successful sign-in.
  Future<void> goAfterAuth({bool fallbackToLogin = false}) async {
    final user = AuthService.currentUser;
    if (user == null) {
      Get.snackbar('Not signed in', 'Please sign in first.');
      return;
    }
    try {
      final profile = await UserService.getProfile(user.uid);
      role = profile.role;
      skillsDone = profile.skillsDone;
      skills
        ..clear()
        ..addAll(profile.skills);
      details = profile.details;
      pushEnabled = await AppPrefs.pushEnabled();
      update();
      openHome();
    } catch (e) {
      Get.snackbar('Could not load your account', '$e');
      if (fallbackToLogin) Get.offAll(() => const LoginScreen());
    }
  }

  /// Opens the first screen that fits the user's role.
  void openHome() {
    // Save this phone's notification token once the account has a role.
    if (role != null && pushEnabled) PushService.saveToken();

    // Live in-app alerts for this user.
    final uid = AuthService.currentUser?.uid;
    if (uid != null && role != null) {
      Get.find<NotificationsController>().start(uid, role);
    }

    switch (role) {
      case null:
        Get.offAll(() => const RoleSelectionScreen());
      case UserRole.seeker:
        Get.find<JobsController>().loadJobs(); // pick up newly posted jobs
        // Skills are asked only once, right after the account is created.
        Get.offAll(
          () => skillsDone ? const MainScreen() : const AddSkillsScreen(),
        );
      case UserRole.employer:
        Get.offAll(() => const EmployerMainScreen());
    }
  }

  Future<void> logout() async {
    await PushService.removeToken(); // before sign-out: needs the signed-in user
    Get.find<NotificationsController>().stop();
    await AuthService.signOut();
    skills.clear();
    skillsDone = false;
    role = null;
    _name = null;
    details = const SeekerDetails();
    Get.find<JobsController>().clearTracking();
    Get.find<MainController>().setIndex(0);
    Get.offAll(() => const LoginScreen());
  }
}
