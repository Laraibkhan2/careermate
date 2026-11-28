import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../model/job_model.dart';
import '../model/notification_model.dart';
import '../model/skills.dart';
import '../services/job_service.dart';
import '../services/notification_service.dart';
import 'main_controller.dart';

/// Form state of the "Post a job" screen, also used to edit a posted job
/// (pass [editing]).
class PostJobController extends GetxController {
  PostJobController({this.editing});

  static const types = ['Full-time', 'Part-time', 'Contract', 'Internship'];

  /// The job being edited; null when posting a new one.
  final JobModel? editing;

  bool get isEditing => editing != null;

  @override
  void onInit() {
    super.onInit();
    final job = editing;
    if (job == null) return;
    title.text = job.title;
    company.text = job.company;
    location.text = job.location;
    description.text = job.description;
    if (types.contains(job.type)) type = job.type;
    isRemote = job.isRemote;
    skills.addAll(job.requiredSkills);
  }

  final formKey = GlobalKey<FormState>();
  final title = TextEditingController();
  final company = TextEditingController();
  final location = TextEditingController();
  /// The text box where the employer types one skill at a time.
  final skillInput = TextEditingController();

  /// The skills added so far, each shown as its own chip.
  final skills = <String>[];

  /// Shown under the skills box when the form is sent with no skill.
  String? skillsError;
  final description = TextEditingController();

  String type = types.first;
  bool isRemote = false;
  bool isLoading = false;

  // ---- Skills ----

  /// Suggestions for what is typed: app skills not added yet (max 6).
  List<String> get skillSuggestions {
    final q = skillInput.text.trim().toLowerCase();
    final added = skills.map((s) => s.toLowerCase()).toSet();
    return allSkills
        .where((s) => !added.contains(s.toLowerCase()))
        .where((s) => q.isEmpty || s.toLowerCase().contains(q))
        .take(6)
        .toList();
  }

  /// Called on every key press: a comma finishes the skill(s) before it.
  void onSkillTyped(String value) {
    if (value.contains(',')) {
      final parts = value.split(',');
      for (final part in parts.take(parts.length - 1)) {
        _add(part);
      }
      final rest = parts.last.trimLeft();
      skillInput.value = TextEditingValue(
        text: rest,
        selection: TextSelection.collapsed(offset: rest.length),
      );
    }
    update();
  }

  /// Enter / the + button / a suggestion chip.
  void addSkill([String? value]) {
    _add(value ?? skillInput.text);
    if (value == null) skillInput.clear();
    update();
  }

  void _add(String raw) {
    final skill = raw.trim();
    if (skill.isEmpty || skill.length > 30) return;
    final exists = skills.any((s) => s.toLowerCase() == skill.toLowerCase());
    if (!exists) skills.add(skill);
    skillsError = null;
  }

  void removeSkill(String skill) {
    skills.remove(skill);
    update();
  }

  void setType(String value) {
    type = value;
    update();
  }

  void setRemote(bool value) {
    isRemote = value;
    update();
  }

  Future<void> submit() async {
    if (isLoading) return;
    // A skill typed but not added yet still counts.
    if (skillInput.text.trim().isNotEmpty) addSkill();
    skillsError = skills.isEmpty ? 'Add at least one skill' : null;
    final formOk = formKey.currentState!.validate();
    if (!formOk || skillsError != null) {
      update();
      return;
    }

    if (isEditing) return _saveChanges();

    isLoading = true;
    update();
    var posted = false;
    var jobId = '';
    try {
      jobId = await JobService.postJob(
        title: title.text.trim(),
        company: company.text.trim(),
        location: location.text.trim(),
        type: type,
        description: description.text.trim(),
        isRemote: isRemote,
        requiredSkills: List<String>.of(skills),
      );
      posted = true;
    } catch (e) {
      Get.snackbar('Could not post the job', '$e');
    } finally {
      isLoading = false;
      update();
    }

    if (posted) {
      Get.snackbar('Job posted', '${title.text.trim()} is now live.');
      final skillText = skills.join(', ');
      NotificationService.send(
        to: Audience.seekers,
        type: NotificationType.match,
        jobId: jobId,
        title: 'New job: ${title.text.trim()}',
        message: '${company.text.trim()} · ${location.text.trim()}'
            '${skillText.isEmpty ? '' : '\nSkills: $skillText'}',
      );
      Get.find<MainController>().setIndex(0); // back to "My Jobs"
    }
  }

  /// Edit mode: updates the job and goes back with the new version.
  Future<void> _saveChanges() async {
    final job = editing!;
    isLoading = true;
    update();
    try {
      await JobService.updateJob(
        job.id,
        title: title.text.trim(),
        company: company.text.trim(),
        location: location.text.trim(),
        type: type,
        description: description.text.trim(),
        isRemote: isRemote,
        requiredSkills: List<String>.of(skills),
      );
      final updated = JobModel(
        id: job.id,
        title: title.text.trim(),
        company: company.text.trim(),
        location: location.text.trim(),
        type: type,
        postedAgo: job.postedAgo,
        description: description.text.trim(),
        requiredSkills: List<String>.of(skills),
        isRemote: isRemote,
        postedBy: job.postedBy,
      );
      // Leave without update(): this form closes now.
      isLoading = false;
      Get.back(result: updated);
      Get.snackbar('Job updated', '${updated.title} was saved.');
    } catch (e) {
      isLoading = false;
      update();
      Get.snackbar('Could not save the job', '$e');
    }
  }

  @override
  void onClose() {
    title.dispose();
    company.dispose();
    location.dispose();
    skillInput.dispose();
    description.dispose();
    super.onClose();
  }
}