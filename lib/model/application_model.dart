import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/time_ago.dart';
import 'job_model.dart';

/// Where an application stands. The employer changes it; the job seeker
/// sees it in the "My jobs" tracker through [jobStatus].
///   applied -> interviewing (interview scheduled) -> hired
///   any step -> rejected
enum ApplicationStatus {
  applied('Applied', JobStatus.applied),
  interviewing('Interview', JobStatus.interviewing),
  hired('Hired', JobStatus.hired),
  rejected('Rejected', JobStatus.archived);

  const ApplicationStatus(this.label, this.jobStatus);

  final String label;
  final JobStatus jobStatus;

  static ApplicationStatus fromName(Object? name) =>
      values.where((s) => s.name == name).firstOrNull ?? applied;
}

/// One document of the `applications` collection.
class ApplicationModel {
  ApplicationModel({
    required this.id,
    required this.jobId,
    required this.jobTitle,
    required this.company,
    required this.seekerId,
    required this.seekerName,
    required this.seekerEmail,
    required this.seekerSkills,
    this.seekerPhone = '',
    this.seekerLocation = '',
    this.seekerHeadline = '',
    this.seekerLinkedin = '',
    this.seekerPortfolio = '',
    this.cvId = '',
    this.cvName = '',
    required this.employerId,
    required this.status,
    required this.appliedAt,
    this.interviewAt,
    this.interviewMode = '',
    this.interviewPlace = '',
    this.interviewNote = '',
    this.interviewConfirmed = false,
  });

  final String id;
  final String jobId;
  final String jobTitle;
  final String company;
  final String seekerId;
  final String seekerName;
  final String seekerEmail;
  final List<String> seekerSkills;
  final String seekerPhone;
  final String seekerLocation;
  final String seekerHeadline;
  final String seekerLinkedin;
  final String seekerPortfolio;

  /// The CV that was attached when the person applied.
  final String cvId;
  final String cvName;
  final String employerId;
  final DateTime? appliedAt;
  ApplicationStatus status;

  // ---- Interview (set by the employer when they pick "Interview") ----

  DateTime? interviewAt;

  /// "Online", "On-site" or "Phone".
  String interviewMode;

  /// Meeting link, office address or phone number.
  String interviewPlace;

  /// Anything the employer wants the person to know or bring.
  String interviewNote;

  /// True once the job seeker tapped "I'll attend".
  bool interviewConfirmed;

  bool get hasInterview => interviewAt != null;

  String get appliedAgo => timeAgo(appliedAt);

  bool get hasCv => cvId.isNotEmpty;

  String get displayName => seekerName.isEmpty ? 'Job seeker' : seekerName;

  String get initials {
    final parts = displayName.split(' ').where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory ApplicationModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return ApplicationModel(
      id: doc.id,
      jobId: data['jobId'] ?? '',
      jobTitle: data['jobTitle'] ?? '',
      company: data['company'] ?? '',
      seekerId: data['seekerId'] ?? '',
      seekerName: data['seekerName'] ?? '',
      seekerEmail: data['seekerEmail'] ?? '',
      seekerSkills: List<String>.from(data['seekerSkills'] ?? const []),
      seekerPhone: data['seekerPhone'] ?? '',
      seekerLocation: data['seekerLocation'] ?? '',
      seekerHeadline: data['seekerHeadline'] ?? '',
      seekerLinkedin: data['seekerLinkedin'] ?? '',
      seekerPortfolio: data['seekerPortfolio'] ?? '',
      cvId: data['cvId'] ?? '',
      cvName: data['cvName'] ?? '',
      employerId: data['employerId'] ?? '',
      status: ApplicationStatus.fromName(data['status']),
      appliedAt: (data['appliedAt'] as Timestamp?)?.toDate(),
      interviewAt: (data['interviewAt'] as Timestamp?)?.toDate(),
      interviewMode: data['interviewMode'] ?? '',
      interviewPlace: data['interviewPlace'] ?? '',
      interviewNote: data['interviewNote'] ?? '',
      interviewConfirmed: data['interviewConfirmed'] ?? false,
    );
  }
}
