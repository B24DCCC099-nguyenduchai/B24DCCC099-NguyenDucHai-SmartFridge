import 'package:flutter/material.dart';

import '../models.dart';
import 'app_widgets.dart';

class IngredientInput {
  const IngredientInput(this.name, this.quantity, this.unit);

  final String name;
  final double quantity;
  final String unit;
}

class IngredientList extends StatelessWidget {
  const IngredientList({
    super.key,
    required this.ingredients,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Ingredient> ingredients;
  final VoidCallback onAdd;
  final ValueChanged<Ingredient> onEdit;
  final ValueChanged<Ingredient> onDelete;

  @override
  Widget build(BuildContext context) {
    if (ingredients.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const EmptyHint(
                icon: Icons.kitchen_outlined,
                message: 'Danh sách nguyên liệu đang trống.',
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: const Text('Thêm nguyên liệu'),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: ingredients.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = ingredients[index];
        return Card(
          elevation: 0,
          color: Colors.white,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFE6F2E9),
              child: Text(
                ingredientEmoji(item.name),
                style: const TextStyle(fontSize: 20),
              ),
            ),
            title: Text(
              item.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text('${formatQuantity(item.quantity)} ${item.unit}'),
            onTap: () => onEdit(item),
            trailing: PopupMenuButton<String>(
              onSelected: (value) =>
                  value == 'edit' ? onEdit(item) : onDelete(item),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                PopupMenuItem(value: 'delete', child: Text('Xóa')),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<IngredientInput?> showIngredientDialog(
  BuildContext context, {
  Ingredient? ingredient,
}) {
  return showDialog<IngredientInput>(
    context: context,
    builder: (_) => _IngredientDialog(ingredient: ingredient),
  );
}

class _IngredientDialog extends StatefulWidget {
  const _IngredientDialog({this.ingredient});

  final Ingredient? ingredient;

  @override
  State<_IngredientDialog> createState() => _IngredientDialogState();
}

class _IngredientDialogState extends State<_IngredientDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _quantity;
  late final TextEditingController _unit;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.ingredient?.name ?? '');
    _quantity = TextEditingController(
      text: widget.ingredient == null
          ? '1'
          : formatQuantity(widget.ingredient!.quantity),
    );
    _unit = TextEditingController(text: widget.ingredient?.unit ?? 'cái');
  }

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _unit.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final normalizedQuantity = _quantity.text.trim().replaceAll(',', '.');
    Navigator.pop(
      context,
      IngredientInput(
        _name.text.trim(),
        double.parse(normalizedQuantity),
        _unit.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.ingredient == null
            ? 'Thêm nguyên liệu'
            : 'Chỉnh sửa nguyên liệu',
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Tên nguyên liệu',
                hintText: 'Ví dụ: Cà chua',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nhập tên nguyên liệu.'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _quantity,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Số lượng',
                      hintText: '1',
                    ),
                    validator: (value) {
                      final number = double.tryParse(
                        (value ?? '').trim().replaceAll(',', '.'),
                      );
                      return number == null || number <= 0
                          ? 'Nhập số lớn hơn 0.'
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _unit,
                    decoration: const InputDecoration(
                      labelText: 'Đơn vị',
                      hintText: 'cái',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Lưu')),
      ],
    );
  }
}
