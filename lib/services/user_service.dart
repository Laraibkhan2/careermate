import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/notification_model.dart';
import '../model/user_role.dart';
import 'notification_service.dart';

/// Contact and career details a job seeker fills in on "Edit profile".
/// They are copied into every application, so the employer sees them.
class SeekerDetails {
  const SeekerDetails({
    this.phone = '',
    this.location = '',
    this.headline = '',
    this.linkedin = '',
    this.portfolio = '',
    this.cvId = '',
    this.cvName = '',
  });

  final String phone;
  final String location;

  /// One line about the person, e.g. "Junior Flutter developer".
  final String headline;
  final String linkedin;

  /// GitHub, Behance or a personal website (optional).
  final String portfolio;

  /// Id of the uploaded CV in the `cvs` collection (see CvService).
  final String cvId;

  /// Original file name of the CV, e.g. "Ali_Khan_CV.pdf".
  final String cvName;

  bool get hasCv => cvId.isNotEmpty;

  factory SeekerDetails.fromMap(Map<String, dynamic> data) => SeekerDetails(
    phone: data['phone'] ?? '',
    location: data['location'] ?? '',
    headline: data['headline'] ?? '',
    linkedin: data['linkedin'] ?? '',
    portfolio: data['portfolio'] ?? '',
    cvId: data['cvId'] ?? '',
    cvName: data['cvName'] ?? '',
  );

  SeekerDetails copyWith({
    String? phone,
    String? location,
    String? headline,
    String? linkedin,
    String? portfolio,
    String? cvId,
    String? cvName,
  }) => SeekerDetails(
    phone: phone ?? this.phone,
    location: location ?? this.location,
    headline: headline ?? this.headline,
    linkedin: linkedin ?? this.linkedin,
    portfolio: portfolio ?? this.portfolio,
    cvId: cvId ?? this.cvId,
    cvName: cvName ?? this.cvName,
  );
}

/// What is stored about a user in the `users` collection.
class UserProfile {
  const UserProfile({
    this.role,
    this.skills = const [],
    this.skillsDone = false,
    this.details = const SeekerDetails(),
  });

  /// null until the user picks a role (first sign-in).
  final UserRole? role;
  final List<String> skills;

  /// True once the user has finished the "Pick your skills" step.
  final bool skillsDone;

  final SeekerDetails details;
}

/// Reads and writes the `users` collection in Firestore.
class UserService {
  UserService._();

  static final _users = FirebaseFirestore.instance.collection('users');

  static Future<UserProfile> getProfile(String uid) async {
    final data = (await _users.doc(uid).get()).data();
    if (data == null) return const UserProfile();
    return UserProfile(
      role: UserRole.values.where((r) => r.name == data['role']).firstOrNull,
      skills: List<String>.from(data['skills'] ?? const []),
      skillsDone: data['skillsDone'] ?? false,
      details: SeekerDetails.fromMap(data),
    );
  }

  static Future<void> createProfile(User user, UserRole role) async {
    await _users.doc(user.uid).set({
      'name': user.displayName ?? '',
      'email': user.email ?? '',
      'role': role.name,
      'skills': <String>[],
      'skillsDone': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await NotificationService.send(
      to: user.uid,
      type: NotificationType.general,
      title: 'Welcome to CareerMate',
      message: role == UserRole.employer
          ? 'Post your first job and review applicants with their CVs.'
          : 'Complete your profile and upload your CV to start applying.',
    );
  }

  static Future<void> saveSkills(String uid, List<String> skills) {
    return _users.doc(uid).update({'skills': skills, 'skillsDone': true});
  }

  /// Saves name and contact details from "Edit profile".
  static Future<void> saveDetails(
    String uid, {
    required String name,
    required SeekerDetails details,
  }) {
    return _users.doc(uid).set({
      'name': name,
      'phone': details.phone,
      'location': details.location,
      'headline': details.headline,
      'linkedin': details.linkedin,
      'portfolio': details.portfolio,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Saves (or clears, with empty strings) the CV link.
  static Future<void> saveCv(String uid, {required String id, required String name}) {
    return _users.doc(uid).set({
      'cvId': id,
      'cvName': name,
      'cvUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
