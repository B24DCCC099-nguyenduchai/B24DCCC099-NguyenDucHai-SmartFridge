import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models.dart';

class AppDatabase {
  AppDatabase._([this._database]);

  @visibleForTesting
  factory AppDatabase.forTesting(Database database) => AppDatabase._(database);

  static final AppDatabase instance = AppDatabase._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final path = join(await getDatabasesPath(), 'smart_fridge.db');
    _database = await openDatabase(
      path,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE Users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT NOT NULL,
            email TEXT NOT NULL COLLATE NOCASE UNIQUE,
            password_hash TEXT NOT NULL,
            password_salt TEXT NOT NULL,
            avatar BLOB
          )
        ''');
        await db.execute('''
          CREATE TABLE Ingredients (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            quantity REAL NOT NULL,
            unit TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES Users(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE Recipes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            ingredients TEXT NOT NULL,
            instructions TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES Users(id) ON DELETE CASCADE
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE Users ADD COLUMN avatar BLOB');
        }
        if (oldVersion < 3) {
          await normalizeDuplicateIngredients(db);
        }
      },
    );
    return _database!;
  }

  Future<UserAccount> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final db = await database;
    final salt = _newSalt();
    try {
      final id = await db.insert('Users', {
        'username': username.trim(),
        'email': email.trim().toLowerCase(),
        'password_hash': _passwordHash(password, salt),
        'password_salt': salt,
      });
      return UserAccount(
        id: id,
        username: username.trim(),
        email: email.trim(),
      );
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const FormatException('Email này đã được đăng ký.');
      }
      rethrow;
    }
  }

  Future<UserAccount?> signIn({
    required String email,
    required String password,
  }) async {
    final db = await database;
    final rows = await db.query(
      'Users',
      where: 'email = ?',
      whereArgs: [email.trim()],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final row = rows.first;
    final salt = row['password_salt']! as String;
    if (!_constantTimeEquals(
      row['password_hash']! as String,
      _passwordHash(password, salt),
    )) {
      return null;
    }
    return _userFromRow(row);
  }

  Future<UserAccount> updateProfile({
    required int userId,
    required String username,
    Uint8List? avatarBytes,
  }) async {
    final trimmedUsername = username.trim();
    if (trimmedUsername.isEmpty) {
      throw const FormatException('Vui lòng nhập tên hiển thị.');
    }

    final db = await database;
    final values = <String, Object?>{'username': trimmedUsername};
    if (avatarBytes != null) values['avatar'] = avatarBytes;
    final updated = await db.update(
      'Users',
      values,
      where: 'id = ?',
      whereArgs: [userId],
    );
    if (updated != 1) {
      throw StateError('Không tìm thấy tài khoản cần cập nhật.');
    }
    final rows = await db.query(
      'Users',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError('Không thể tải lại thông tin tài khoản.');
    }
    return _userFromRow(rows.first);
  }

  Future<UserStats> getUserStats(int userId) async {
    final db = await database;
    final ingredients = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM Ingredients WHERE user_id = ?', [
        userId,
      ]),
    );
    final recipes = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM Recipes WHERE user_id = ?', [
        userId,
      ]),
    );
    return UserStats(
      ingredientCount: ingredients ?? 0,
      savedRecipeCount: recipes ?? 0,
    );
  }

  Future<List<Ingredient>> getIngredients(int userId) async {
    final db = await database;
    final rows = await db.query(
      'Ingredients',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Ingredient.fromMap).toList();
  }

  Future<IngredientSaveOutcome> saveIngredient({
    int? id,
    required int userId,
    required String name,
    required double quantity,
    required String unit,
  }) async {
    final db = await database;
    final trimmedName = name.trim();
    final trimmedUnit = unit.trim();
    return db.transaction((txn) async {
      if (id != null) {
        await txn.update(
          'Ingredients',
          {
            'user_id': userId,
            'name': trimmedName,
            'quantity': quantity,
            'unit': trimmedUnit,
          },
          where: 'id = ? AND user_id = ?',
          whereArgs: [id, userId],
        );
        return IngredientSaveOutcome.updated;
      }

      final rows = await txn.query(
        'Ingredients',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      final normalizedName = _normalizeIngredientText(trimmedName);
      final normalizedUnit = _normalizeIngredientText(trimmedUnit);
      Map<String, Object?>? match;
      for (final row in rows) {
        if (_normalizeIngredientText(row['name']! as String) ==
                normalizedName &&
            _normalizeIngredientText(row['unit']! as String) ==
                normalizedUnit) {
          match = row;
          break;
        }
      }

      if (match != null) {
        await txn.update(
          'Ingredients',
          {'quantity': (match['quantity']! as num).toDouble() + quantity},
          where: 'id = ? AND user_id = ?',
          whereArgs: [match['id'], userId],
        );
        return IngredientSaveOutcome.merged;
      }

      await txn.insert('Ingredients', {
        'user_id': userId,
        'name': trimmedName,
        'quantity': quantity,
        'unit': trimmedUnit,
      });
      return IngredientSaveOutcome.added;
    });
  }

  Future<DetectedIngredientSaveResult> saveDetectedIngredients({
    required int userId,
    required List<String> names,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'Ingredients',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      final existingNames = rows
          .map((row) => _normalizeIngredientText(row['name']! as String))
          .toSet();
      var addedCount = 0;
      var skippedCount = 0;

      for (final rawName in names) {
        final name = rawName.trim();
        if (name.isEmpty) continue;
        final normalizedName = _normalizeIngredientText(name);
        if (!existingNames.add(normalizedName)) {
          skippedCount++;
          continue;
        }
        await txn.insert('Ingredients', {
          'user_id': userId,
          'name': name,
          'quantity': 1,
          'unit': 'phần',
        });
        addedCount++;
      }

      return DetectedIngredientSaveResult(
        addedCount: addedCount,
        skippedCount: skippedCount,
      );
    });
  }

  Future<void> deleteIngredient(int id, int userId) async {
    final db = await database;
    await db.delete(
      'Ingredients',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  Future<bool> saveRecipe(int userId, Recipe recipe) async {
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'Recipes',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      final encodedIngredients = jsonEncode(recipe.ingredients);
      final encodedInstructions = jsonEncode(recipe.instructions);
      final isDuplicate = rows.any(
        (row) =>
            _normalizeIngredientText(row['name']! as String) ==
                _normalizeIngredientText(recipe.name) &&
            row['ingredients'] == encodedIngredients &&
            row['instructions'] == encodedInstructions,
      );
      if (isDuplicate) return false;

      await txn.insert('Recipes', {
        'user_id': userId,
        'name': recipe.name,
        'ingredients': encodedIngredients,
        'instructions': encodedInstructions,
      });
      return true;
    });
  }

  Future<List<SavedRecipe>> getSavedRecipes(int userId) async {
    final db = await database;
    final rows = await db.query(
      'Recipes',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'id DESC',
    );
    return rows.map((row) {
      final ingredients = jsonDecode(row['ingredients']! as String);
      final instructions = jsonDecode(row['instructions']! as String);
      if (ingredients is! List || instructions is! List) {
        throw const FormatException('Dữ liệu công thức đã lưu không hợp lệ.');
      }
      return SavedRecipe(
        id: row['id']! as int,
        name: row['name']! as String,
        ingredients: ingredients.whereType<String>().toList(),
        instructions: instructions.whereType<String>().toList(),
      );
    }).toList();
  }

  Future<void> deleteSavedRecipe(int recipeId, int userId) async {
    final db = await database;
    await db.delete(
      'Recipes',
      where: 'id = ? AND user_id = ?',
      whereArgs: [recipeId, userId],
    );
  }

  UserAccount _userFromRow(Map<String, Object?> row) {
    final avatar = row['avatar'];
    return UserAccount(
      id: row['id']! as int,
      username: row['username']! as String,
      email: row['email']! as String,
      avatarBytes: avatar is Uint8List ? avatar : null,
    );
  }

  @visibleForTesting
  static Future<void> normalizeDuplicateIngredients(DatabaseExecutor db) async {
    final rows = await db.query('Ingredients', orderBy: 'id ASC');
    final groups = <String, List<Map<String, Object?>>>{};
    for (final row in rows) {
      final key = jsonEncode([
        row['user_id'],
        _normalizeIngredientText(row['name']! as String),
        _normalizeIngredientText(row['unit']! as String),
      ]);
      groups.putIfAbsent(key, () => []).add(row);
    }

    for (final group in groups.values) {
      if (group.length < 2) continue;
      final total = group.fold<double>(
        0,
        (sum, row) => sum + (row['quantity']! as num).toDouble(),
      );
      final first = group.first;
      await db.update(
        'Ingredients',
        {'quantity': total},
        where: 'id = ?',
        whereArgs: [first['id']],
      );
      for (final duplicate in group.skip(1)) {
        await db.delete(
          'Ingredients',
          where: 'id = ?',
          whereArgs: [duplicate['id']],
        );
      }
    }
  }

  String _newSalt() {
    final random = Random.secure();
    return List<int>.generate(
      16,
      (_) => random.nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  String _passwordHash(String password, String saltHex) {
    const iterations = 100000;
    final salt = List<int>.generate(
      saltHex.length ~/ 2,
      (index) =>
          int.parse(saltHex.substring(index * 2, index * 2 + 2), radix: 16),
    );
    final passwordBytes = utf8.encode(password);
    final hmac = Hmac(sha256, passwordBytes);
    var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = List<int>.from(u);
    for (var iteration = 1; iteration < iterations; iteration++) {
      u = hmac.convert(u).bytes;
      for (var index = 0; index < result.length; index++) {
        result[index] ^= u[index];
      }
    }

    return result.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  bool _constantTimeEquals(String first, String second) {
    if (first.length != second.length) return false;
    var difference = 0;
    for (var index = 0; index < first.length; index++) {
      difference |= first.codeUnitAt(index) ^ second.codeUnitAt(index);
    }
    return difference == 0;
  }
}

String _normalizeIngredientText(String value) => value.trim().toLowerCase();
