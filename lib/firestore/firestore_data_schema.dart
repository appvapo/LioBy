import 'package:cloud_firestore/cloud_firestore.dart';

/// User profile data schema
class UserProfile {
  UserProfile({
    required this.uid,
    required this.email,
    required this.createdAt,
    this.displayName,
    this.photoUrl,
    this.activeChildId,
  });

  final String uid;
  final String email;
  final DateTime createdAt;
  final String? displayName;
  final String? photoUrl;
  final String? activeChildId;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        uid: json['uid'] as String,
        email: json['email'] as String,
        createdAt: (json['created_at'] as Timestamp).toDate(),
        displayName: json['display_name'] as String?,
        photoUrl: json['photo_url'] as String?,
        activeChildId: json['active_child_id'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'created_at': Timestamp.fromDate(createdAt),
        'display_name': displayName,
        'photo_url': photoUrl,
        'active_child_id': activeChildId,
      };
}

/// Child profile data schema
class ChildProfileData {
  ChildProfileData({required this.id, required this.firstName, required this.createdAt});
  final String id;
  final String firstName;
  final DateTime createdAt;

  factory ChildProfileData.fromJson(Map<String, dynamic> json) => ChildProfileData(
        id: json['id'] as String,
        firstName: json['first_name'] as String,
        createdAt: (json['created_at'] as Timestamp).toDate(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'first_name': firstName,
        'created_at': Timestamp.fromDate(createdAt),
      };
}

/// Suivi event data schema
class SuiviEventData {
  SuiviEventData({
    required this.id,
    required this.type,
    required this.time,
    this.ml,
    this.sleepDurationMinutes,
    this.coucheKind,
    this.bfDurationMinutes,
    this.bfSide,
    this.bfLeftMinutes,
    this.bfRightMinutes,
    required this.createdAt,
  });

  final String id;
  final String type; // 'couche', 'biberon', 'allaitement', 'lit'
  final DateTime time;
  final int? ml; // for biberon
  final int? sleepDurationMinutes; // for lit
  final String? coucheKind; // for couche: Pipi/Caca/Mixte
  // Legacy single-side breastfeeding fields
  final int? bfDurationMinutes; // for allaitement (legacy)
  final String? bfSide; // 'Gauche' | 'Droit' (legacy)
  // New dual-side breastfeeding fields
  final int? bfLeftMinutes; // left breast duration
  final int? bfRightMinutes; // right breast duration
  final DateTime createdAt;

  factory SuiviEventData.fromJson(Map<String, dynamic> json) => SuiviEventData(
        id: json['id'] as String,
        type: json['type'] as String,
        time: (json['time'] as Timestamp).toDate(),
        ml: json['ml'] as int?,
        sleepDurationMinutes: json['sleep_duration_minutes'] as int?,
        coucheKind: json['couche_kind'] as String?,
        bfDurationMinutes: (json['bf_duration_minutes'] as num?)?.toInt(),
        bfSide: json['bf_side'] as String?,
        bfLeftMinutes: (json['bf_left_minutes'] as num?)?.toInt(),
        bfRightMinutes: (json['bf_right_minutes'] as num?)?.toInt(),
        createdAt: (json['created_at'] as Timestamp).toDate(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'time': Timestamp.fromDate(time),
        'ml': ml,
        'sleep_duration_minutes': sleepDurationMinutes,
        'couche_kind': coucheKind,
        'bf_duration_minutes': bfDurationMinutes,
        'bf_side': bfSide,
        'bf_left_minutes': bfLeftMinutes,
        'bf_right_minutes': bfRightMinutes,
        'created_at': Timestamp.fromDate(createdAt),
      };
}

/// Treatment data schema
class TreatmentData {
  TreatmentData({
    required this.id,
    required this.name,
    required this.createdAt,
    this.description,
    this.frequency,
    this.isActive = true,
    this.dosesPerDay,
    this.durationDays,
    this.color,
  });

  final String id;
  final String name;
  final DateTime createdAt;
  final String? description;
  final String? frequency; // e.g., "2x/day", "morning", etc.
  final bool isActive;
  final int? dosesPerDay; // number of intakes per day
  final int? durationDays; // planned duration in days
  final int? color; // ARGB color int

  factory TreatmentData.fromJson(Map<String, dynamic> json) => TreatmentData(
        id: json['id'] as String,
        name: json['name'] as String,
        createdAt: (json['created_at'] as Timestamp).toDate(),
        description: json['description'] as String?,
        frequency: json['frequency'] as String?,
        isActive: json['is_active'] as bool? ?? true,
        dosesPerDay: (json['doses_per_day'] as num?)?.toInt(),
        durationDays: (json['duration_days'] as num?)?.toInt(),
        color: (json['color'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'created_at': Timestamp.fromDate(createdAt),
        'description': description,
        'frequency': frequency,
        'is_active': isActive,
        'doses_per_day': dosesPerDay,
        'duration_days': durationDays,
        'color': color,
      };
}

/// Treatment check data schema
class TreatmentCheckData {
  TreatmentCheckData({
    required this.id,
    required this.treatmentId,
    required this.time,
    this.notes,
  });

  final String id;
  final String treatmentId;
  final DateTime time;
  final String? notes;

  factory TreatmentCheckData.fromJson(Map<String, dynamic> json) => TreatmentCheckData(
        id: json['id'] as String,
        treatmentId: json['treatment_id'] as String,
        time: (json['time'] as Timestamp).toDate(),
        notes: json['notes'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'treatment_id': treatmentId,
        'time': Timestamp.fromDate(time),
        'notes': notes,
      };
}

/// Appointment/RDV data schema
class AppointmentData {
  AppointmentData({
    required this.id,
    required this.title,
    required this.date,
    required this.createdAt,
    this.description,
    this.location,
    this.doctorName,
    this.isCompleted = false,
    this.isImportant = false,
  });

  final String id;
  final String title;
  final DateTime date;
  final DateTime createdAt;
  final String? description;
  final String? location;
  final String? doctorName;
  final bool isCompleted;
  final bool isImportant;

  factory AppointmentData.fromJson(Map<String, dynamic> json) => AppointmentData(
        id: json['id'] as String,
        title: json['title'] as String,
        date: (json['date'] as Timestamp).toDate(),
        createdAt: (json['created_at'] as Timestamp).toDate(),
        description: json['description'] as String?,
        location: json['location'] as String?,
        doctorName: json['doctor_name'] as String?,
        isCompleted: json['is_completed'] as bool? ?? false,
        isImportant: json['is_important'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': Timestamp.fromDate(date),
        'created_at': Timestamp.fromDate(createdAt),
        'description': description,
        'location': location,
        'doctor_name': doctorName,
        'is_completed': isCompleted,
        'is_important': isImportant,
      };
}

/// Tips/Astuces data schema
class TipData {
  TipData({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    required this.authorId,
    required this.createdAt,
    this.tags = const [],
    this.likes = 0,
    this.isPublished = true,
  });

  final String id;
  final String title;
  final String content;
  final String category; // e.g., "alimentation", "sommeil", "santé"
  final String authorId;
  final DateTime createdAt;
  final List<String> tags;
  final int likes;
  final bool isPublished;

  factory TipData.fromJson(Map<String, dynamic> json) => TipData(
        id: json['id'] as String,
        title: json['title'] as String,
        content: json['content'] as String,
        category: json['category'] as String,
        authorId: json['author_id'] as String,
        createdAt: (json['created_at'] as Timestamp).toDate(),
        tags: List<String>.from(json['tags'] as List? ?? []),
        likes: json['likes'] as int? ?? 0,
        isPublished: json['is_published'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'category': category,
        'author_id': authorId,
        'created_at': Timestamp.fromDate(createdAt),
        'tags': tags,
        'likes': likes,
        'is_published': isPublished,
      };
}