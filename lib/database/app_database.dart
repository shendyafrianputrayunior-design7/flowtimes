import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Medications,
    Reminders,
    JournalEntries,
    Appointments,
    DailyActivities,
    Documents,
    Caregivers,
    UserProfiles,
    MetricPoints,
    ShareTokens,
    EmergencyAccessCodes,
    SyncOutbox,
    SyncMeta,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      // ── Migration version 1 → 2 ──────────────────────────────
      if (from < 2) {
        await m.addColumn(userProfiles, userProfiles.phone);
        await m.addColumn(documents, documents.storagePath);
        await m.addColumn(documents, documents.downloadUrl);
        await m.addColumn(documents, documents.mimeType);
        await m.addColumn(documents, documents.sizeBytes);
        await m.addColumn(documents, documents.createdAt);
        await m.addColumn(caregivers, caregivers.status);
        await m.addColumn(caregivers, caregivers.invitedAt);
        await m.addColumn(shareTokens, shareTokens.redeemed);
        await m.addColumn(shareTokens, shareTokens.redeemedAt);
        await m.addColumn(emergencyAccessCodes, emergencyAccessCodes.redeemed);
        await m.addColumn(
          emergencyAccessCodes,
          emergencyAccessCodes.redeemedAt,
        );
      }

      // ── Migration version 2 → 3 ──────────────────────────────
      if (from < 3) {
        await m.createTable(appointments);
        await m.createTable(dailyActivities);
      }
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'careplus',
      web: kIsWeb
          ? DriftWebOptions(
              sqlite3Wasm: Uri.parse('sqlite3.wasm'),
              driftWorker: Uri.parse('drift_worker.js'),
            )
          : null,
    );
  }
}
