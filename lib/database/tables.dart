import 'package:drift/drift.dart';

// ── Shared Sync Columns ──────────────────────────────────────────────────────

mixin SyncColumns on Table {
  TextColumn get userId => text()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
}

// ── Medications ──────────────────────────────────────────────────────────────

@DataClassName('MedicationRow')
class Medications extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get dose => text()();
  TextColumn get condition => text()();
  IntColumn get refills => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Reminders ────────────────────────────────────────────────────────────────

@DataClassName('ReminderRow')
class Reminders extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get medicationName => text()();
  IntColumn get hour => integer()();
  IntColumn get minute => integer()();
  TextColumn get days => text()(); // JSON list of bools
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Journal Entries ──────────────────────────────────────────────────────────

@DataClassName('JournalEntryRow')
class JournalEntries extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get date => text()();
  TextColumn get facility => text()();
  TextColumn get title => text()();
  TextColumn get person => text()();
  TextColumn get note => text()();
  TextColumn get tags => text()(); // JSON list
  IntColumn get iconCodePoint => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Appointments / Jadwal Pemeriksaan ────────────────────────────────────────

@DataClassName('AppointmentRow')
class Appointments extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get facility => text()();
  TextColumn get doctor => text()();
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Daily Activities / Aktivitas Harian ──────────────────────────────────────

@DataClassName('DailyActivityRow')
class DailyActivities extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get category => text()();
  DateTimeColumn get date => dateTime()();
  IntColumn get hour => integer()();
  IntColumn get minute => integer()();
  TextColumn get note => text()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Documents ────────────────────────────────────────────────────────────────

@DataClassName('DocumentRow')
class Documents extends Table with SyncColumns {
  TextColumn get id => text()();
  IntColumn get iconCodePoint => integer()();
  TextColumn get name => text()();
  TextColumn get source => text()();
  TextColumn get ocrText => text().nullable()();
  TextColumn get storagePath => text().nullable()();
  TextColumn get downloadUrl => text().nullable()();
  TextColumn get mimeType => text().nullable()();
  IntColumn get sizeBytes => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Caregivers ───────────────────────────────────────────────────────────────

@DataClassName('CaregiverRow')
class Caregivers extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get relation => text()();
  TextColumn get phone => text()();
  TextColumn get role => text()();
  BoolColumn get notificationsEnabled =>
      boolean().withDefault(const Constant(true))();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  DateTimeColumn get invitedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── User Profiles ────────────────────────────────────────────────────────────

@DataClassName('UserProfileRow')
class UserProfiles extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get initials => text()();
  TextColumn get phone => text().withDefault(const Constant('—'))();
  IntColumn get age => integer()();
  TextColumn get bloodType => text()();
  TextColumn get height => text()();
  TextColumn get patientId => text()();
  TextColumn get hba1c => text()();
  TextColumn get bpAvg => text()();
  TextColumn get weight => text()();
  TextColumn get allergies => text()(); // JSON list
  TextColumn get emergencyName => text()();
  TextColumn get emergencyRelation => text()();
  TextColumn get emergencyPhone => text()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Metric Points ────────────────────────────────────────────────────────────

@DataClassName('MetricPointRow')
class MetricPoints extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get seriesKey => text()();
  TextColumn get label => text()();
  TextColumn get unit => text()();
  DateTimeColumn get date => dateTime()();
  RealColumn get value => real()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Share Tokens ─────────────────────────────────────────────────────────────

@DataClassName('ShareTokenRow')
class ShareTokens extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get token => text()();
  TextColumn get doctorName => text()();
  DateTimeColumn get expiresAt => dateTime()();
  BoolColumn get redeemed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get redeemedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Emergency Access Codes ───────────────────────────────────────────────────

@DataClassName('EmergencyAccessRow')
class EmergencyAccessCodes extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get code => text()();
  DateTimeColumn get expiresAt => dateTime()();
  TextColumn get scope => text()();
  BoolColumn get redeemed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get redeemedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Sync Outbox ──────────────────────────────────────────────────────────────

@DataClassName('SyncOutboxRow')
class SyncOutbox extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()(); // create | update | delete
  TextColumn get payloadJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ── Sync Meta ────────────────────────────────────────────────────────────────

@DataClassName('SyncMetaRow')
class SyncMeta extends Table {
  TextColumn get key => text()();
  TextColumn get userId => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key, userId};
}
