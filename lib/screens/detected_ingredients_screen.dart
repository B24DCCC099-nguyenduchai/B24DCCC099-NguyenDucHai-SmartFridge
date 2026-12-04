import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models.dart';

class DetectedIngredientsScreen extends StatefulWidget {
  const DetectedIngredientsScreen({
    super.key,
    required this.imageBytes,
    required this.ingredients,
    required this.onSave,
  });

  final Uint8List imageBytes;
  final List<String> ingredients;
  final Future<DetectedIngredientSaveResult> Function(List<String>) onSave;

  @override
  State<DetectedIngredientsScreen> createState() =>
      _DetectedIngredientsScreenState();
}

class _DetectedIngredientsScreenState extends State<DetectedIngredientsScreen> {
  late final List<String> _ingredients;
  final _newIngredient = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ingredients = List.of(widget.ingredients);
  }

  @override
  void dispose() {
    _newIngredient.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_ingredients.isEmpty) return;
    setState(() => _saving = true);
    try {
      final result = await widget.onSave(_ingredients);
      if (mounted) Navigator.pop(context, result);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể lưu nguyên liệu: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _add() {
    final value = _newIngredient.text.trim();
    if (value.isEmpty ||
        _ingredients.any((item) => item.toLowerCase() == value.toLowerCase())) {
      return;
    }
    setState(() => _ingredients.add(value));
    _newIngredient.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Xác nhận nguyên liệu')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.memory(
              widget.imageBytes,
              height: 230,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'AI nhận diện được',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Kiểm tra danh sách, bỏ mục sai hoặc thêm nguyên liệu còn thiếu.',
          ),
          const SizedBox(height: 14),
          if (_ingredients.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Danh sách trống. Thêm nguyên liệu trước khi lưu.'),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: _ingredients
                  .map(
                    (name) => InputChip(
                      label: Text(name),
                      onDeleted: () =>
                          setState(() => _ingredients.remove(name)),
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newIngredient,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _add(),
                  decoration: const InputDecoration(
                    labelText: 'Thêm nguyên liệu',
                    prefixIcon: Icon(Icons.add),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _add, icon: const Icon(Icons.add)),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving || _ingredients.isEmpty ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Đang lưu...' : 'Lưu nguyên liệu'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        ],
      ),
    );
  }
}
