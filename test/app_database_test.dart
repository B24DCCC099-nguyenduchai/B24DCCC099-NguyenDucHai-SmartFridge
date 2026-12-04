import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:fridge_chef_ai/data/app_database.dart';
import 'package:fridge_chef_ai/models.dart';

void main() {
  late Database database;
  late AppDatabase appDatabase;

  setUp(() async {
    sqfliteFfiInit();
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE Ingredients (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id INTEGER NOT NULL,
              name TEXT NOT NULL,
              quantity REAL NOT NULL,
              unit TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE Recipes (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id INTEGER NOT NULL,
              name TEXT NOT NULL,
              ingredients TEXT NOT NULL,
              instructions TEXT NOT NULL
            )
          ''');
        },
      ),
    );
    appDatabase = AppDatabase.forTesting(database);
  });

  tearDown(() => database.close());

  test(
    'manual add merges case-insensitive same-name and same-unit entries',
    () async {
      final first = await appDatabase.saveIngredient(
        userId: 7,
        name: 'Ớt',
        quantity: 2,
        unit: 'quả',
      );
      final second = await appDatabase.saveIngredient(
        userId: 7,
        name: 'ớt',
        quantity: 3,
        unit: 'QUẢ',
      );

      final ingredients = await appDatabase.getIngredients(7);
      expect(first, IngredientSaveOutcome.added);
      expect(second, IngredientSaveOutcome.merged);
      expect(ingredients, hasLength(1));
      expect(ingredients.single.name, 'Ớt');
      expect(ingredients.single.quantity, 5);
    },
  );

  test(
    'manual add keeps the same ingredient in a different unit separate',
    () async {
      await appDatabase.saveIngredient(
        userId: 7,
        name: 'Cà chua',
        quantity: 2,
        unit: 'quả',
      );
      await appDatabase.saveIngredient(
        userId: 7,
        name: 'cà chua',
        quantity: 500,
        unit: 'gram',
      );

      final ingredients = await appDatabase.getIngredients(7);
      expect(ingredients, hasLength(2));
      expect(ingredients.map((item) => item.quantity), containsAll([2, 500]));
    },
  );

  test('AI skips existing names and duplicates in one scan without changing quantity', () async {
    await appDatabase.saveIngredient(
      userId: 7,
      name: 'Ớt',
      quantity: 4,
      unit: 'quả',
    );

    final result = await appDatabase.saveDetectedIngredients(
      userId: 7,
      names: ['ớt', 'Sữa', 'sữa'],
    );

    final ingredients = await appDatabase.getIngredients(7);
    expect(result.addedCount, 1);
    expect(result.skippedCount, 2);
    expect(result.message, 'Đã thêm 1 nguyên liệu, bỏ qua 2 mục đã có.');
    expect(ingredients, hasLength(2));
    expect(ingredients.singleWhere((item) => item.name == 'Ớt').quantity, 4);
  });

  test(
    'editing an ingredient does not merge it with an existing row',
    () async {
      await appDatabase.saveIngredient(
        userId: 7,
        name: 'Cà chua',
        quantity: 2,
        unit: 'quả',
      );
      await appDatabase.saveIngredient(
        userId: 7,
        name: 'Trứng',
        quantity: 3,
        unit: 'quả',
      );
      final ingredients = await appDatabase.getIngredients(7);
      final tomato = ingredients.singleWhere((item) => item.name == 'Cà chua');

      final result = await appDatabase.saveIngredient(
        id: tomato.id,
        userId: 7,
        name: 'Trứng',
        quantity: 5,
        unit: 'quả',
      );

      final updated = await appDatabase.getIngredients(7);
      expect(result, IngredientSaveOutcome.updated);
      expect(updated, hasLength(2));
      expect(updated.where((item) => item.name == 'Trứng'), hasLength(2));
    },
  );

  test(
    'upgrade normalization combines duplicates without merging units',
    () async {
      await database.insert('Ingredients', {
        'user_id': 7,
        'name': 'Ớt',
        'quantity': 2,
        'unit': 'quả',
      });
      await database.insert('Ingredients', {
        'user_id': 7,
        'name': 'ớt',
        'quantity': 3,
        'unit': 'QUẢ',
      });
      await database.insert('Ingredients', {
        'user_id': 7,
        'name': 'Ớt',
        'quantity': 100,
        'unit': 'gram',
      });

      await database.transaction(AppDatabase.normalizeDuplicateIngredients);

      final ingredients = await appDatabase.getIngredients(7);
      expect(ingredients, hasLength(2));
      expect(
        ingredients.map((item) => (item.unit, item.quantity)),
        containsAll([('quả', 5), ('gram', 100)]),
      );
    },
  );

  test('saving the same recipe twice does not add a duplicate', () async {
    final original = Recipe(
      name: 'Trứng xào cà chua',
      ingredients: ['2 quả trứng', '1 quả cà chua'],
      instructions: ['Đánh trứng.', 'Xào cùng cà chua.'],
    );
    final sameRecipeDifferentNameCase = Recipe(
      name: 'TRỨNG XÀO CÀ CHUA',
      ingredients: original.ingredients,
      instructions: original.instructions,
    );

    expect(await appDatabase.saveRecipe(7, original), isTrue);
    expect(
      await appDatabase.saveRecipe(7, sameRecipeDifferentNameCase),
      isFalse,
    );
    expect(await appDatabase.getSavedRecipes(7), hasLength(1));
  });

  test(
    'recipe is only duplicate when name, ingredients, and steps all match',
    () async {
      final original = Recipe(
        name: 'Trứng xào cà chua',
        ingredients: ['2 quả trứng', '1 quả cà chua'],
        instructions: ['Đánh trứng.', 'Xào cùng cà chua.'],
      );
      await appDatabase.saveRecipe(7, original);

      expect(
        await appDatabase.saveRecipe(
          7,
          Recipe(
            name: original.name,
            ingredients: ['1 quả cà chua', '2 quả trứng'],
            instructions: original.instructions,
          ),
        ),
        isTrue,
      );
      expect(
        await appDatabase.saveRecipe(
          7,
          Recipe(
            name: original.name,
            ingredients: original.ingredients,
            instructions: ['Nấu chín trứng và cà chua.'],
          ),
        ),
        isTrue,
      );
      expect(
        await appDatabase.saveRecipe(
          7,
          Recipe(
            name: 'Trứng sốt cà chua',
            ingredients: original.ingredients,
            instructions: original.instructions,
          ),
        ),
        isTrue,
      );
      expect(await appDatabase.saveRecipe(8, original), isTrue);
      expect(await appDatabase.getSavedRecipes(7), hasLength(4));
      expect(await appDatabase.getSavedRecipes(8), hasLength(1));
    },
  );
}
