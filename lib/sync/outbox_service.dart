import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';

class OutboxService {
  OutboxService(this._db);

  final AppDatabase _db;

  static const Uuid _uuid = Uuid();

  // ============================================================
  // ENQUEUE
  // ============================================================

  /// Menambahkan operasi ke Outbox secara mandiri.
  ///
  /// Penghapusan operasi lama dan penambahan operasi baru
  /// dilakukan dalam satu transaksi database.
  Future<void> enqueue({
    required String userId,
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, dynamic> payload,
  }) {
    return _db.transaction(
      () => enqueueInTransaction(
        userId: userId,
        entityType: entityType,
        entityId: entityId,
        operation: operation,
        payload: payload,
      ),
    );
  }

  // ============================================================
  // ENQUEUE IN TRANSACTION
  // ============================================================

  /// Digunakan ketika pemanggil sudah berada di dalam transaksi.
  ///
  /// Jangan membungkus method ini dengan transaksi baru.
  Future<void> enqueueInTransaction({
    required String userId,
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, dynamic> payload,
  }) async {
    // Validasi input.
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID tidak boleh kosong.');
    }

    if (entityType.trim().isEmpty) {
      throw ArgumentError('Entity type tidak boleh kosong.');
    }

    if (entityId.trim().isEmpty) {
      throw ArgumentError('Entity ID tidak boleh kosong.');
    }

    const allowedOperations = {'create', 'update', 'delete'};

    if (!allowedOperations.contains(operation)) {
      throw ArgumentError('Operasi Outbox tidak valid: $operation');
    }

    // Pastikan payload dapat dikonversi menjadi JSON.
    final payloadJson = jsonEncode(payload);

    // Hapus operasi sebelumnya untuk entitas yang sama.
    await (_db.delete(_db.syncOutbox)..where(
          (t) =>
              t.userId.equals(userId) &
              t.entityType.equals(entityType) &
              t.entityId.equals(entityId),
        ))
        .go();

    // Masukkan operasi terbaru.
    await _db
        .into(_db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            id: _uuid.v4(),
            userId: userId,
            entityType: entityType,
            entityId: entityId,
            operation: operation,
            payloadJson: payloadJson,
            createdAt: DateTime.now().toUtc(),
          ),
        );
  }

  // ============================================================
  // PENDING
  // ============================================================

  /// Mengambil semua operasi yang masih menunggu sinkronisasi.
  Future<List<SyncOutboxRow>> pending(String userId) {
    return (_db.select(_db.syncOutbox)
          ..where((t) => t.userId.equals(userId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
  }

  // ============================================================
  // REMOVE
  // ============================================================

  /// Menghapus operasi berdasarkan ID Outbox.
  Future<void> remove(String id) async {
    await (_db.delete(_db.syncOutbox)..where((t) => t.id.equals(id))).go();
  }

  // ============================================================
  // REMOVE FOR ENTITY
  // ============================================================

  /// Menghapus semua operasi untuk satu entitas dan pengguna.
  Future<void> removeForEntity({
    required String userId,
    required String entityType,
    required String entityId,
  }) async {
    await (_db.delete(_db.syncOutbox)..where(
          (t) =>
              t.userId.equals(userId) &
              t.entityType.equals(entityType) &
              t.entityId.equals(entityId),
        ))
        .go();
  }

  // ============================================================
  // MARK ATTEMPT
  // ============================================================

  /// Mencatat percobaan sinkronisasi yang gagal.
  ///
  /// Jumlah percobaan ditambah satu dan pesan error disimpan
  /// agar kegagalan dapat ditelusuri.
  Future<void> markAttempt(String id, String error) async {
    await _db.transaction(() async {
      final row = await (_db.select(
        _db.syncOutbox,
      )..where((t) => t.id.equals(id))).getSingleOrNull();

      if (row == null) return;

      await (_db.update(_db.syncOutbox)..where((t) => t.id.equals(id))).write(
        SyncOutboxCompanion(
          attempts: Value(row.attempts + 1),
          lastError: Value(error),
        ),
      );
    });
  }
}
