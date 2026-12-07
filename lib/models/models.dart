
import 'package:flutter/material.dart';

export 'medication_model.dart';

// ── Auth / Onboarding ────────────────────────────────────────────────────────

class OnboardingPage {
  final IconData icon;
  final String title;
  final String subtitle;

  const OnboardingPage({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

// ── User ─────────────────────────────────────────────────────────────────────

class UserProfile {
  final String name;
  final String initials;
  final String phone;
  final int age;
  final String bloodType;
  final String height;
  final String patientId;
  final String hba1c;
  final String bpAvg;
  final String weight;
  final List<String> allergies;
  final EmergencyContact emergencyContact;

  const UserProfile({
    required this.name,
    required this.initials,
    required this.phone,
    required this.age,
    required this.bloodType,
    required this.height,
    required this.patientId,
    required this.hba1c,
    required this.bpAvg,
    required this.weight,
    required this.allergies,
    required this.emergencyContact,
  });

  UserProfile copyWith({
    String? name,
    String? initials,
    String? phone,
    int? age,
    String? bloodType,
    String? height,
    String? patientId,
    String? hba1c,
    String? bpAvg,
    String? weight,
    List<String>? allergies,
    EmergencyContact? emergencyContact,
  }) {
    return UserProfile(
      name: name ?? this.name,
      initials: initials ?? this.initials,
      phone: phone ?? this.phone,
      age: age ?? this.age,
      bloodType: bloodType ?? this.bloodType,
      height: height ?? this.height,
      patientId: patientId ?? this.patientId,
      hba1c: hba1c ?? this.hba1c,
      bpAvg: bpAvg ?? this.bpAvg,
      weight: weight ?? this.weight,
      allergies: allergies ?? this.allergies,
      emergencyContact: emergencyContact ?? this.emergencyContact,
    );
  }
}

// ── Emergency ────────────────────────────────────────────────────────────────

class EmergencyContact {
  final String name;
  final String relation;
  final String phone;

  const EmergencyContact({
    required this.name,
    required this.relation,
    required this.phone,
  });
}

class EmergencyAccessCode {
  final String code;
  final DateTime expiresAt;
  final String scope;

  EmergencyAccessCode({
    required this.code,
    required this.expiresAt,
    required this.scope,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

// ── Medications / Reminders ──────────────────────────────────────────────────

class Reminder {
  final String id;
  final String medicationName;
  final TimeOfDay time;
  final List<bool> days;
  bool enabled;

  Reminder({
    required this.id,
    required this.medicationName,
    required this.time,
    required this.days,
    this.enabled = true,
  });

  Reminder copyWith({
    String? id,
    String? medicationName,
    TimeOfDay? time,
    List<bool>? days,
    bool? enabled,
  }) {
    return Reminder(
      id: id ?? this.id,
      medicationName: medicationName ?? this.medicationName,
      time: time ?? this.time,
      days: days ?? this.days,
      enabled: enabled ?? this.enabled,
    );
  }

  String get daysLabel {
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final active = <String>[];

    for (int i = 0; i < 7; i++) {
      if (i < days.length && days[i]) {
        active.add(labels[i]);
      }
    }

    if (active.length == 7) return 'Every day';
    return active.join(' · ');
  }
}

// ── Journal ──────────────────────────────────────────────────────────────────

class JournalEntry {
  final String id;
  final String type;
  final String date;
  final String facility;
  final String title;
  final String person;
  final String note;
  final List<String> tags;
  final IconData icon;

  JournalEntry({
    required this.id,
    required this.type,
    required this.date,
    required this.facility,
    required this.title,
    required this.person,
    required this.note,
    required this.tags,
    required this.icon,
  });
}

// ── Appointments ────────────────────────────────────────────────────────────

class Appointment {
  final String id;
  final String title;
  final String facility;
  final String doctor;
  final DateTime date;
  final String note;

  Appointment({
    required this.id,
    required this.title,
    required this.facility,
    required this.doctor,
    required this.date,
    required this.note,
  });

  Appointment copyWith({
    String? id,
    String? title,
    String? facility,
    String? doctor,
    DateTime? date,
    String? note,
  }) {
    return Appointment(
      id: id ?? this.id,
      title: title ?? this.title,
      facility: facility ?? this.facility,
      doctor: doctor ?? this.doctor,
      date: date ?? this.date,
      note: note ?? this.note,
    );
  }
}

// ── Daily Activities ─────────────────────────────────────────────────────────

class DailyActivity {
  final String id;
  final String title;
  final String category;
  final DateTime date;
  final int hour;
  final int minute;
  final String note;
  final bool isCompleted;

  DailyActivity({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.hour,
    required this.minute,
    required this.note,
    this.isCompleted = false,
  });

  DailyActivity copyWith({
    String? id,
    String? title,
    String? category,
    DateTime? date,
    int? hour,
    int? minute,
    String? note,
    bool? isCompleted,
  }) {
    return DailyActivity(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      date: date ?? this.date,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      note: note ?? this.note,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

// ── Records / Documents ──────────────────────────────────────────────────────

// ── Records / Documents ──────────────────────────────────────────────────────

class MedicalDocument {
  final String id;
  final IconData icon;
  final String name;
  final String source;
  final String? ocrText;

  // Lokasi file di penyimpanan lokal Android.
  final String? localPath;

  // Informasi file di penyimpanan cloud.
  final String? storagePath;
  final String? downloadUrl;

  // Metadata file.
  final String? mimeType;
  final int? sizeBytes;
  final DateTime? createdAt;

  MedicalDocument({
    required this.id,
    required this.icon,
    required this.name,
    required this.source,
    this.ocrText,
    this.localPath,
    this.storagePath,
    this.downloadUrl,
    this.mimeType,
    this.sizeBytes,
    this.createdAt,
  });

  bool get hasLocalFile =>
      localPath != null && localPath!.isNotEmpty;

  bool get hasCloudFile =>
      storagePath != null && storagePath!.isNotEmpty;

  bool get hasDownloadUrl =>
      downloadUrl != null && downloadUrl!.isNotEmpty;

  bool get isPdf => mimeType == 'application/pdf';

  bool get isImage =>
      mimeType == 'image/jpeg' || mimeType == 'image/png';

  MedicalDocument copyWith({
    String? ocrText,
    String? localPath,
    String? storagePath,
    String? downloadUrl,
    String? mimeType,
    int? sizeBytes,
    DateTime? createdAt,
  }) {
    return MedicalDocument(
      id: id,
      icon: icon,
      name: name,
      source: source,
      ocrText: ocrText ?? this.ocrText,
      localPath: localPath ?? this.localPath,
      storagePath: storagePath ?? this.storagePath,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      mimeType: mimeType ?? this.mimeType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

// ── Record Share Token ───────────────────────────────────────────────────────

class RecordShareToken {
  final String id;
  final String token;
  final String doctorName;
  final DateTime expiresAt;
  final bool redeemed;
  final DateTime? redeemedAt;

  RecordShareToken({
    required this.id,
    required this.token,
    required this.doctorName,
    required this.expiresAt,
    this.redeemed = false,
    this.redeemedAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

// ── Caregiver ────────────────────────────────────────────────────────────────

enum CaregiverRole {
  fullAccess,
  viewOnly,
  medsOnly,
}

class Caregiver {
  final String id;
  final String name;
  final String relation;
  final String phone;
  final CaregiverRole role;
  final bool notificationsEnabled;
  final String status;
  final DateTime? invitedAt;

  Caregiver({
    required this.id,
    required this.name,
    required this.relation,
    required this.phone,
    required this.role,
    this.notificationsEnabled = true,
    this.status = 'pending',
    this.invitedAt,
  });

  Caregiver copyWith({
    CaregiverRole? role,
    bool? notificationsEnabled,
    String? status,
    DateTime? invitedAt,
  }) {
    return Caregiver(
      id: id,
      name: name,
      relation: relation,
      phone: phone,
      role: role ?? this.role,
      notificationsEnabled:
      notificationsEnabled ?? this.notificationsEnabled,
      status: status ?? this.status,
      invitedAt: invitedAt ?? this.invitedAt,
    );
  }

  String get roleLabel {
    switch (role) {
      case CaregiverRole.fullAccess:
        return 'Full access';
      case CaregiverRole.viewOnly:
        return 'View only';
      case CaregiverRole.medsOnly:
        return 'Meds only';
    }
  }
}

// ── Metrics ──────────────────────────────────────────────────────────────────

class MetricPoint {
  final DateTime date;
  final double value;

  const MetricPoint({
    required this.date,
    required this.value,
  });
}

class MetricSeries {
  final String label;
  final String unit;
  final List<MetricPoint> points;

  const MetricSeries({
    required this.label,
    required this.unit,
    required this.points,
  });

  double get latest =>
      points.isEmpty ? 0 : points.last.value;

  double get min => points.isEmpty
      ? 0
      : points.map((p) => p.value).reduce(
        (a, b) => a < b ? a : b,
  );

  double get max => points.isEmpty
      ? 0
      : points.map((p) => p.value).reduce(
        (a, b) => a > b ? a : b,
  );
}
