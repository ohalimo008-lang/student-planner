import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

class PlannerRepository {
  PlannerRepository._();

  static final PlannerRepository instance = PlannerRepository._();
  final AppDatabase _store = AppDatabase.instance;

  Future<Database> get _db => _store.database;

  Future<int> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final db = await _db;
    final salt = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    final saltText = base64Encode(salt);
    final hash = _hash(password, saltText);
    return db.insert('users', {
      'full_name': fullName.trim(),
      'email': email.trim().toLowerCase(),
      'password_hash': hash,
      'password_salt': saltText,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  Future<Map<String, Object?>?> login(String email, String password) async {
    final db = await _db;
    final users = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (users.isEmpty) return null;
    final user = users.first;
    if (_hash(password, user['password_salt']! as String) !=
        user['password_hash']) {
      return null;
    }
    return {
      'id': user['id'],
      'full_name': user['full_name'],
      'email': user['email'],
      'created_at': user['created_at'],
    };
  }

  Future<Map<String, Object?>?> user(int id) async {
    final rows = await (await _db).query(
      'users',
      columns: ['id', 'full_name', 'email', 'created_at'],
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> updateProfile({
    required int userId,
    required String fullName,
    required String email,
  }) async {
    await (await _db).update(
      'users',
      {'full_name': fullName.trim(), 'email': email.trim().toLowerCase()},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<bool> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final db = await _db;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [userId]);
    if (rows.isEmpty) return false;
    final old = rows.first;
    if (_hash(currentPassword, old['password_salt']! as String) !=
        old['password_hash']) {
      return false;
    }
    final salt = base64Encode(
      List<int>.generate(16, (_) => Random.secure().nextInt(256)),
    );
    await db.update(
      'users',
      {'password_salt': salt, 'password_hash': _hash(newPassword, salt)},
      where: 'id = ?',
      whereArgs: [userId],
    );
    return true;
  }

  Future<List<Map<String, Object?>>> list(
    String table,
    int userId, {
    String? orderBy,
    String? search,
    List<String> searchColumns = const [],
    String? filterColumn,
    Object? filterValue,
  }) async {
    final db = await _db;
    final clauses = <String>['user_id = ?'];
    final args = <Object?>[userId];
    if (search != null &&
        search.trim().isNotEmpty &&
        searchColumns.isNotEmpty) {
      clauses.add(
        '(${searchColumns.map((column) => '$column LIKE ?').join(' OR ')})',
      );
      args.addAll(
        List<Object?>.filled(searchColumns.length, '%${search.trim()}%'),
      );
    }
    if (filterColumn != null && filterValue != null) {
      clauses.add('$filterColumn = ?');
      args.add(filterValue);
    }
    return db.query(
      table,
      where: clauses.join(' AND '),
      whereArgs: args,
      orderBy: orderBy ?? 'created_at DESC',
    );
  }

  Future<int> save(
    String table,
    int userId,
    Map<String, Object?> values, {
    int? id,
  }) async {
    final db = await _db;
    final data = Map<String, Object?>.from(values)..['user_id'] = userId;
    if (id == null) return db.insert(table, data);
    return db.update(
      table,
      data,
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  Future<int> delete(String table, int userId, int id) async => (await _db)
      .delete(table, where: 'id = ? AND user_id = ?', whereArgs: [id, userId]);

  Future<int> count(
    String table,
    int userId, {
    String? where,
    List<Object?> args = const [],
  }) async {
    final rows = await (await _db).rawQuery(
      'SELECT COUNT(*) AS total FROM $table WHERE user_id = ?${where == null ? '' : ' AND $where'}',
      [userId, ...args],
    );
    return (rows.first['total']! as int);
  }

  Future<int> totalStudyMinutes(int userId, {DateTime? since}) async {
    final rows = await (await _db).rawQuery(
      'SELECT COALESCE(SUM(duration_minutes), 0) AS total FROM study_history WHERE user_id = ?${since == null ? '' : ' AND completed_at >= ?'}',
      since == null
          ? [userId]
          : [
              userId,
              DateTime(since.year, since.month, since.day).toIso8601String(),
            ],
    );
    return rows.first['total']! as int;
  }

  Future<void> addStudyHistory(
    int userId,
    int minutes, {
    String sessionType = 'Study',
    int? subjectId,
  }) async {
    await (await _db).insert('study_history', {
      'user_id': userId,
      'subject_id': subjectId,
      'duration_minutes': minutes,
      'session_type': sessionType,
      'completed_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> setSetting(int userId, String key, String value) async {
    await (await _db).insert('app_settings', {
      'user_id': userId,
      'setting_key': key,
      'setting_value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getSetting(int userId, String key) async {
    final rows = await (await _db).query(
      'app_settings',
      columns: ['setting_value'],
      where: 'user_id = ? AND setting_key = ?',
      whereArgs: [userId, key],
    );
    return rows.isEmpty ? null : rows.first['setting_value']! as String;
  }

  Future<Map<String, Object?>> exportData(int userId) async {
    final db = await _db;
    final result = <String, Object?>{};
    for (final table in [
      'subjects',
      'tasks',
      'assignments',
      'exams',
      'study_sessions',
      'notes',
      'study_history',
      'app_settings',
    ]) {
      result[table] = await db.query(
        table,
        where: 'user_id = ?',
        whereArgs: [userId],
      );
    }
    return result;
  }

  Future<void> clearUserData(int userId) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final table in [
        'study_history',
        'notes',
        'study_sessions',
        'exams',
        'assignments',
        'tasks',
        'subjects',
        'app_settings',
      ]) {
        await txn.delete(table, where: 'user_id = ?', whereArgs: [userId]);
      }
    });
  }

  Future<void> importData(int userId, Map<String, dynamic> data) async {
    const deleteOrder = [
      'study_history',
      'notes',
      'study_sessions',
      'exams',
      'assignments',
      'tasks',
      'subjects',
      'app_settings',
    ];
    const tables = [
      'subjects',
      'tasks',
      'assignments',
      'exams',
      'study_sessions',
      'notes',
      'study_history',
      'app_settings',
    ];
    final db = await _db;
    await db.transaction((txn) async {
      for (final table in deleteOrder) {
        await txn.delete(table, where: 'user_id = ?', whereArgs: [userId]);
      }
      final subjectIds = <int, int>{};
      for (final table in tables) {
        final records = data[table];
        if (records is! List) continue;
        for (final entry in records) {
          if (entry is! Map) continue;
          final row = Map<String, Object?>.from(entry);
          final oldId = row.remove('id');
          final oldSubjectId = row['subject_id'];
          if (oldSubjectId is int) {
            row['subject_id'] = subjectIds[oldSubjectId];
          }
          row['user_id'] = userId;
          final newId = await txn.insert(table, row);
          if (table == 'subjects' && oldId is int) {
            subjectIds[oldId] = newId;
          }
        }
      }
    });
  }
}
