import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final path = join(await getDatabasesPath(), 'smart_fridge.db');
    _database = await openDatabase(
      path,
      version: 1,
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
            password_salt TEXT NOT NULL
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
    return UserAccount(
      id: row['id']! as int,
      username: row['username']! as String,
      email: row['email']! as String,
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

  Future<void> saveIngredient({
    int? id,
    required int userId,
    required String name,
    required double quantity,
    required String unit,
  }) async {
    final db = await database;
    final values = {
      'user_id': userId,
      'name': name.trim(),
      'quantity': quantity,
      'unit': unit.trim(),
    };
    if (id == null) {
      await db.insert('Ingredients', values);
    } else {
      await db.update(
        'Ingredients',
        values,
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, userId],
      );
    }
  }

  Future<void> deleteIngredient(int id, int userId) async {
    final db = await database;
    await db.delete(
      'Ingredients',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  Future<void> saveRecipe(int userId, Recipe recipe) async {
    final db = await database;
    await db.insert('Recipes', {
      'user_id': userId,
      'name': recipe.name,
      'ingredients': jsonEncode(recipe.ingredients),
      'instructions': jsonEncode(recipe.instructions),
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
