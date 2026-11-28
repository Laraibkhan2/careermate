import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../model/application_model.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/date_text.dart';
import '../../components/dialogs/custom_button.dart';
import '../../components/dialogs/custom_text_field.dart';
import '../../components/segmented_tabs.dart';

/// What the employer entered in the "Schedule interview" sheet.
class InterviewPlan {
  const InterviewPlan({
    required this.at,
    required this.mode,
    required this.place,
    required this.note,
  });

  final DateTime at;
  final String mode;
  final String place;
  final String note;
}

/// Bottom sheet: date, time, type (online / on-site / phone), link or
/// address, and a note. Returns an [InterviewPlan], or null if closed.
class ScheduleInterviewSheet extends StatefulWidget {
  const ScheduleInterviewSheet({super.key, required this.app});

  final ApplicationModel app;

  static const modes = ['Online', 'On-site', 'Phone'];

  static Future<InterviewPlan?> show(ApplicationModel app) {
    return Get.bottomSheet<InterviewPlan>(
      ScheduleInterviewSheet(app: app),
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
  }

  @override
  State<ScheduleInterviewSheet> createState() => _ScheduleInterviewSheetState();
}

class _ScheduleInterviewSheetState extends State<ScheduleInterviewSheet> {
  final _formKey = GlobalKey<FormState>();
  final _place = TextEditingController();
  final _note = TextEditingController();
  late DateTime _date;
  late TimeOfDay _time;
  int _mode = 0;

  @override
  void initState() {
    super.initState();
    final app = widget.app;
    final at = app.interviewAt ?? DateTime.now().add(const Duration(days: 2));
    _date = DateTime(at.year, at.month, at.day);
    _time = app.interviewAt == null
        ? const TimeOfDay(hour: 11, minute: 0)
        : TimeOfDay.fromDateTime(at);
    final i = ScheduleInterviewSheet.modes.indexOf(app.interviewMode);
    _mode = i < 0 ? 0 : i;
    _place.text = app.interviewPlace;
    _note.text = app.interviewNote;
  }

  @override
  void dispose() {
    _place.dispose();
    _note.dispose();
    super.dispose();
  }

  DateTime get _at => DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  String get _placeLabel => switch (_mode) {
    0 => 'Meeting link *',
    1 => 'Office address *',
    _ => 'Phone number to call *',
  };

  String get _placeHint => switch (_mode) {
    0 => 'https://meet.google.com/...',
    1 => 'Office 4, Shahrah-e-Faisal, Karachi',
    _ => '+92 300 1234567',
  };

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(now) ? now : _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 180)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_at.isBefore(DateTime.now())) {
      Get.snackbar('Pick a later time', 'The interview time has already passed.');
      return;
    }
    Get.back(
      result: InterviewPlan(
        at: _at,
        mode: ScheduleInterviewSheet.modes.elementAt(_mode),
        place: _place.text.trim(),
        note: _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  widget.app.hasInterview ? 'Reschedule interview' : 'Schedule interview',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${widget.app.displayName} · ${widget.app.jobTitle}',
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: _PickerBox(
                        icon: Icons.event_rounded,
                        label: 'Date',
                        value: DateText.date(_date),
                        onTap: _pickDate,
                      ),
                    ),
                    Expanded(
                      child: _PickerBox(
                        icon: Icons.schedule_rounded,
                        label: 'Time',
                        value: DateText.time(_at),
                        onTap: _pickTime,
                      ),
                    ),
                  ],
                ),
                SegmentedTabs(
                  labels: ScheduleInterviewSheet.modes,
                  selectedIndex: _mode,
                  onChanged: (i) => setState(() => _mode = i),
                ),
                CustomTextField(
                  label: _placeLabel,
                  hint: _placeHint,
                  controller: _place,
                  icon: switch (_mode) {
                    0 => Icons.link_rounded,
                    1 => Icons.place_outlined,
                    _ => Icons.phone_outlined,
                  },
                  keyboardType: switch (_mode) {
                    0 => TextInputType.url,
                    2 => TextInputType.phone,
                    _ => TextInputType.streetAddress,
                  },
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'This is required' : null,
                ),
                CustomTextField(
                  label: 'Note for the candidate (optional)',
                  hint: 'e.g. Bring your laptop; 2 rounds, about 45 minutes',
                  controller: _note,
                  icon: Icons.sticky_note_2_outlined,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                ),
                CustomButton(
                  text: widget.app.hasInterview ? 'Update and notify' : 'Send invite',
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerBox extends StatelessWidget {
  const _PickerBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.whiteColour,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Row(
              spacing: 6,
              children: [
                Icon(icon, size: 16, color: AppColors.primary),
                Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
