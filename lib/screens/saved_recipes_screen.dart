import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models.dart';
import '../widgets/app_widgets.dart';
import '../widgets/recipe_details_sheet.dart';

class SavedRecipesScreen extends StatefulWidget {
  SavedRecipesScreen({
    super.key,
    required this.userId,
    required this.refreshToken,
    Future<List<SavedRecipe>> Function(int userId)? loadRecipes,
    Future<void> Function(int recipeId, int userId)? deleteRecipe,
  }) : _loadRecipes = loadRecipes ?? AppDatabase.instance.getSavedRecipes,
       _deleteRecipe = deleteRecipe ?? AppDatabase.instance.deleteSavedRecipe;

  final int userId;
  final int refreshToken;
  final Future<List<SavedRecipe>> Function(int userId) _loadRecipes;
  final Future<void> Function(int recipeId, int userId) _deleteRecipe;

  @override
  State<SavedRecipesScreen> createState() => _SavedRecipesScreenState();
}

class _SavedRecipesScreenState extends State<SavedRecipesScreen> {
  List<SavedRecipe> _recipes = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  @override
  void didUpdateWidget(covariant SavedRecipesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken ||
        oldWidget.userId != widget.userId) {
      _loadRecipes();
    }
  }

  Future<void> _loadRecipes() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final recipes = await widget._loadRecipes(widget.userId);
      if (mounted) setState(() => _recipes = recipes);
    } catch (error) {
      if (mounted) setState(() => _error = 'Không thể tải công thức: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deleteRecipe(SavedRecipe recipe) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa công thức?'),
        content: Text('Bạn muốn xóa "${recipe.name}" khỏi danh sách đã lưu?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget._deleteRecipe(recipe.id, widget.userId);
      await _loadRecipes();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể xóa công thức: $error')),
        );
      }
    }
  }

  Future<void> _openRecipe(SavedRecipe recipe) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => RecipeDetailsSheet(recipe: recipe.toRecipe()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _loadRecipes,
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }
    if (_recipes.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: EmptyHint(
            icon: Icons.bookmark_border,
            message: 'Chưa có công thức nào được lưu.',
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _recipes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final recipe = _recipes[index];
        return Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: const BorderSide(color: Color(0xFFE7EAE4)),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFFFF1C8),
              child: const Icon(Icons.soup_kitchen, color: Color(0xFF856400)),
            ),
            title: Text(
              recipe.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${recipe.ingredients.length} nguyên liệu · ${recipe.instructions.length} bước',
            ),
            onTap: () => _openRecipe(recipe),
            trailing: IconButton(
              tooltip: 'Xóa công thức',
              onPressed: () => _deleteRecipe(recipe),
              icon: const Icon(Icons.delete_outline, color: Color(0xFF5795A5)),
            ),
          ),
        );
      },
    );
  }
}
