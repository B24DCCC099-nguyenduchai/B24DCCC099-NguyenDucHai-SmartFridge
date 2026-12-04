import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models.dart';
import '../services/gemini_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/recipe_details_sheet.dart';

class RecipeSuggestions extends StatefulWidget {
  const RecipeSuggestions({
    super.key,
    required this.userId,
    required this.ingredients,
    required this.onRecipeSaved,
    this.suggestRecipes,
    this.saveRecipe,
  });

  final int userId;
  final List<Ingredient> ingredients;
  final VoidCallback onRecipeSaved;
  final Future<List<Recipe>> Function(List<String>)? suggestRecipes;
  final Future<bool> Function(int, Recipe)? saveRecipe;

  @override
  State<RecipeSuggestions> createState() => _RecipeSuggestionsState();
}

class _RecipeSuggestionsState extends State<RecipeSuggestions> {
  final _gemini = GeminiService();
  List<Recipe> _recipes = [];
  bool _loading = false;
  String? _error;

  Future<void> _suggest() async {
    if (widget.ingredients.isEmpty) {
      setState(() => _error = 'Hãy thêm nguyên liệu trước khi tìm món ăn.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ingredientNames = widget.ingredients
          .map((item) => item.name)
          .toList();
      final recipes = await (widget.suggestRecipes?.call(ingredientNames) ??
          _gemini.suggestRecipes(ingredientNames));
      if (mounted) setState(() => _recipes = recipes);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is GeminiException
              ? error.message
              : 'Không thể lấy gợi ý: $error',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openRecipe(Recipe recipe) async {
    final messenger = ScaffoldMessenger.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => RecipeDetailsSheet(
        recipe: recipe,
        onSave: () async {
          try {
            final saved =
                await (widget.saveRecipe?.call(widget.userId, recipe) ??
                    AppDatabase.instance.saveRecipe(widget.userId, recipe));
            if (!saved) {
              if (!context.mounted) return;
              Navigator.pop(context);
              if (mounted) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Công thức này đã được lưu trước đó.'),
                  ),
                );
              }
              return;
            }
          } catch (error) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Không thể lưu công thức: $error')),
              );
            }
            return;
          }
          widget.onRecipeSaved();
          if (!context.mounted) return;
          Navigator.pop(context);
          if (mounted) {
            _showSavedMessage();
          }
        },
      ),
    );
  }

  void _showSavedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã lưu công thức vào tài khoản của bạn.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ingredients.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: EmptyHint(
            icon: Icons.restaurant_menu,
            message: 'Thêm nguyên liệu vào tủ lạnh để AI tìm món phù hợp.',
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text(
          'Nấu món gì hôm nay?',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'AI sẽ gợi ý món ăn từ ${widget.ingredients.length} nguyên liệu bạn đang có.',
          style: TextStyle(color: Colors.grey.shade700),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 0,
          children: widget.ingredients
              .map(
                (item) => Chip(
                  label: Text(item.name),
                  backgroundColor: const Color(0xFFE5F1E8),
                  side: const BorderSide(color: Color(0xFFD4E4D8)),
                  visualDensity: VisualDensity.compact,
                  labelStyle: const TextStyle(
                    color: Color(0xFF315B42),
                    fontSize: 11,
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _loading ? null : _suggest,
          icon: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome),
          label: Text(_loading ? 'Đang tìm món...' : 'Gợi ý món ăn'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            backgroundColor: const Color(0xFFF9C83F),
            foregroundColor: const Color(0xFF4F3B00),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(_error!),
            ),
          ),
        ],
        if (_recipes.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            'Món ăn dành cho bạn',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          ..._recipes.map(
            (recipe) => Card(
              elevation: 0,
              color: Colors.white,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFFFF1C8),
                  child: const Icon(
                    Icons.soup_kitchen,
                    color: Color(0xFF856400),
                  ),
                ),
                title: Text(
                  recipe.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${recipe.ingredients.length} nguyên liệu · ${recipe.instructions.length} bước',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openRecipe(recipe),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
