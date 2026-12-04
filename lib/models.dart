import 'dart:typed_data';

class UserAccount {
  const UserAccount({
    required this.id,
    required this.username,
    required this.email,
    this.avatarBytes,
  });

  final int id;
  final String username;
  final String email;
  final Uint8List? avatarBytes;
}

class UserStats {
  const UserStats({
    required this.ingredientCount,
    required this.savedRecipeCount,
  });

  final int ingredientCount;
  final int savedRecipeCount;
}

class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
  });

  final int id;
  final String name;
  final double quantity;
  final String unit;

  factory Ingredient.fromMap(Map<String, Object?> map) => Ingredient(
    id: map['id'] as int,
    name: map['name'] as String,
    quantity: (map['quantity'] as num).toDouble(),
    unit: map['unit'] as String,
  );
}

class Recipe {
  const Recipe({
    required this.name,
    required this.ingredients,
    required this.instructions,
  });

  final String name;
  final List<String> ingredients;
  final List<String> instructions;
}

class SavedRecipe {
  const SavedRecipe({
    required this.id,
    required this.name,
    required this.ingredients,
    required this.instructions,
  });

  final int id;
  final String name;
  final List<String> ingredients;
  final List<String> instructions;

  Recipe toRecipe() =>
      Recipe(name: name, ingredients: ingredients, instructions: instructions);
}
