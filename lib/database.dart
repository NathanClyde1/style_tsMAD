import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// The single database object shared by the screens and initialised in main().
late final AppDatabase db;

class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  /// Opens styles.db in the app's private database directory.
  /// Tests pass inMemoryDatabasePath so no file is written to disk.
  static Future<AppDatabase> open([String? databasePath]) async {
    final path = databasePath ?? join(await getDatabasesPath(), 'styles.db');
    final database = await openDatabase(
      path,
      version: 1,
      onConfigure: (database) => database.execute('PRAGMA foreign_keys = ON'),
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE users(
            id            INTEGER PRIMARY KEY AUTOINCREMENT,
            email         TEXT NOT NULL UNIQUE,
            password_hash TEXT NOT NULL,
            salt          TEXT NOT NULL,
            aesthetic     TEXT,
            created_at    TEXT NOT NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE outfits(
            id         INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            category   TEXT NOT NULL,
            title      TEXT NOT NULL,
            notes      TEXT NOT NULL DEFAULT '',
            image      BLOB NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
        await database.execute(
          'CREATE INDEX idx_outfits_user ON outfits(user_id, category)',
        );
      },
    );
    return AppDatabase._(database);
  }

  Future<void> close() => _db.close();

  static String _newSalt() {
    final random = Random.secure();
    return base64Encode(List<int>.generate(16, (_) => random.nextInt(256)));
  }

  /// Salt + 10,000 rounds of SHA-256. The plaintext password is never stored.
  static String _hash(String password, String salt) {
    List<int> bytes = utf8.encode('$salt:$password');
    for (var i = 0; i < 10000; i++) {
      bytes = sha256.convert(bytes).bytes;
    }
    return base64Encode(bytes);
  }

  /// Compares equal-length strings without an early exit on a mismatch.
  static bool _same(String a, String b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return difference == 0;
  }

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Future<User> register(String email, String password) async {
    email = email.trim().toLowerCase();
    if (!_emailPattern.hasMatch(email)) {
      throw const AuthException('Please enter a valid email.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }
    final existing = await _db.query(
      'users',
      columns: ['id'],
      where: 'email = ?',
      whereArgs: [email],
    );
    if (existing.isNotEmpty) {
      throw const AuthException('That email is already registered.');
    }

    final salt = _newSalt();
    final id = await _db.insert('users', {
      'email': email,
      'password_hash': _hash(password, salt),
      'salt': salt,
      'aesthetic': null,
      'created_at': DateTime.now().toIso8601String(),
    });
    return User(id, email, null);
  }

  Future<User> login(String email, String password) async {
    email = email.trim().toLowerCase();
    final rows = await _db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AuthException('Wrong email or password.');
    }
    final row = rows.first;
    final hash = _hash(password, row['salt'] as String);
    if (!_same(hash, row['password_hash'] as String)) {
      throw const AuthException('Wrong email or password.');
    }
    return User(row['id'] as int, email, row['aesthetic'] as String?);
  }

  Future<void> setAesthetic(int userId, String aestheticId) async {
    if (aestheticById(aestheticId) == null) {
      throw ArgumentError('Unknown aesthetic $aestheticId');
    }
    await _db.update(
      'users',
      {'aesthetic': aestheticId},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<int> addOutfit({
    required int userId,
    required String category,
    required String title,
    String notes = '',
    required Uint8List image,
  }) {
    return _db.insert('outfits', {
      'user_id': userId,
      'category': category,
      'title': title.trim().isEmpty ? 'Untitled fit' : title.trim(),
      'notes': notes.trim(),
      'image': image,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Returns one user's outfits, newest first. Null category means all styles.
  Future<List<Outfit>> outfits(int userId, {String? category}) async {
    final rows = await _db.query(
      'outfits',
      where: category == null ? 'user_id = ?' : 'user_id = ? AND category = ?',
      whereArgs: category == null ? [userId] : [userId, category],
      orderBy: 'id DESC',
    );
    return rows
        .map(
          (row) => Outfit(
            id: row['id'] as int,
            userId: row['user_id'] as int,
            category: row['category'] as String,
            title: row['title'] as String,
            notes: row['notes'] as String,
            image: row['image'] as Uint8List,
            createdAt: row['created_at'] as String,
          ),
        )
        .toList();
  }

  /// The user ID condition prevents deletion of another user's outfit.
  Future<void> deleteOutfit(int userId, int outfitId) => _db.delete(
    'outfits',
    where: 'id = ? AND user_id = ?',
    whereArgs: [outfitId, userId],
  );
}
