import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/app_database.dart';
import '../models.dart';
import '../services/gemini_service.dart';
import '../widgets/dashboard_tab.dart';
import '../widgets/ingredient_list.dart';
import 'account_screen.dart';
import 'detected_ingredients_screen.dart';
import 'recipe_suggestions_screen.dart';
import 'saved_recipes_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.user, required this.onSignOut});

  final UserAccount user;
  final VoidCallback onSignOut;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _picker = ImagePicker();
  final _gemini = GeminiService();
  List<Ingredient> _ingredients = [];
  int _tabIndex = 0;
  int _savedRecipesRefreshToken = 0;
  bool _loading = true;
  late UserAccount _user;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _loadIngredients();
  }

  Future<void> _openAccount() async {
    final updatedUser = await Navigator.of(context).push<UserAccount>(
      MaterialPageRoute(
        builder: (_) => AccountScreen(
          user: _user,
          onProfileUpdated: (updatedUser) {
            if (mounted) setState(() => _user = updatedUser);
          },
          onSignOut: widget.onSignOut,
        ),
      ),
    );
    if (updatedUser != null && mounted) {
      setState(() => _user = updatedUser);
    }
  }

  Future<void> _loadIngredients() async {
    try {
      final items = await AppDatabase.instance.getIngredients(_user.id);
      if (mounted) {
        setState(() {
          _ingredients = items;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _loading = false);
        _showMessage('Không thể tải nguyên liệu: $error');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addIngredient() async {
    final item = await showIngredientDialog(context);
    if (item == null) return;
    await _saveIngredient(item);
  }

  Future<void> _editIngredient(Ingredient ingredient) async {
    final item = await showIngredientDialog(context, ingredient: ingredient);
    if (item == null) return;
    await _saveIngredient(item, id: ingredient.id);
  }

  Future<void> _saveIngredient(IngredientInput item, {int? id}) async {
    try {
      final outcome = await AppDatabase.instance.saveIngredient(
        id: id,
        userId: _user.id,
        name: item.name,
        quantity: item.quantity,
        unit: item.unit,
      );
      await _loadIngredients();
      if (!mounted) return;
      final message = switch (outcome) {
        IngredientSaveOutcome.added => 'Đã thêm nguyên liệu.',
        IngredientSaveOutcome.merged =>
          'Nguyên liệu đã có; đã cộng dồn số lượng.',
        IngredientSaveOutcome.updated => 'Đã cập nhật nguyên liệu.',
      };
      _showMessage(message);
    } catch (error) {
      if (mounted) _showMessage('Không thể lưu nguyên liệu: $error');
    }
  }

  Future<void> _deleteIngredient(Ingredient ingredient) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa nguyên liệu?'),
        content: Text('Bạn muốn xóa "${ingredient.name}" khỏi danh sách?'),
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
    if (shouldDelete != true) return;
    try {
      await AppDatabase.instance.deleteIngredient(ingredient.id, _user.id);
      await _loadIngredients();
    } catch (error) {
      if (mounted) _showMessage('Không thể xóa nguyên liệu: $error');
    }
  }

  Future<void> _chooseImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: _ImageSourceIcon(icon: Icons.camera_alt_outlined),
                title: const Text(
                  'Chụp ảnh',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: _ImageSourceIcon(icon: Icons.photo_library_outlined),
                title: const Text(
                  'Chọn từ thư viện',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    try {
      final image = await _picker.pickImage(source: source, imageQuality: 85);
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
        _showMessage('Ảnh không hợp lệ hoặc lớn hơn 10 MB. Hãy chọn ảnh khác.');
        return;
      }
      final mimeType = _imageMimeType(image.name);
      if (mimeType == null) {
        _showMessage(
          'Định dạng ảnh chưa được hỗ trợ. Hãy dùng JPEG, PNG hoặc WebP.',
        );
        return;
      }
      if (!mounted) return;
      _showMessage('Đang nhận diện nguyên liệu...');
      final detected = await _gemini.recognizeIngredients(bytes, mimeType);
      if (!mounted) return;
      if (detected.isEmpty) {
        _showMessage('Không tìm thấy nguyên liệu rõ ràng trong ảnh.');
        return;
      }
      final saveResult = await Navigator.of(context)
          .push<DetectedIngredientSaveResult>(
        MaterialPageRoute(
          builder: (_) => DetectedIngredientsScreen(
            imageBytes: bytes,
            ingredients: detected,
            onSave: (names) => AppDatabase.instance.saveDetectedIngredients(
              userId: _user.id,
              names: names,
            ),
          ),
        ),
      );
      if (saveResult != null) {
        await _loadIngredients();
        if (mounted) _showMessage(saveResult.message);
      }
    } on GeminiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (error) {
      if (mounted) _showMessage('Không thể xử lý ảnh: $error');
    }
  }

  String? _imageMimeType(String name) {
    final extension = name.split('.').last.toLowerCase();
    return switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      'SmartFridge',
      'Nguyên liệu',
      'Gợi ý món ăn',
      'Công thức đã lưu',
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[_tabIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Tài khoản',
            onSelected: (value) {
              if (value == 'account') _openAccount();
              if (value == 'logout') widget.onSignOut();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Text(
                  widget.user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const PopupMenuItem(
                value: 'account',
                child: Row(
                  children: [
                    Icon(Icons.person_outline, size: 18),
                    SizedBox(width: 8),
                    Text('Tài khoản'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18, color: Color(0xFFB9473D)),
                    SizedBox(width: 8),
                    Text(
                      'Đăng xuất',
                      style: TextStyle(color: Color(0xFFB9473D)),
                    ),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFF20724D),
                foregroundColor: Colors.white,
                foregroundImage: _user.avatarBytes == null
                    ? null
                    : MemoryImage(_user.avatarBytes!),
                child: _user.avatarBytes == null
                    ? Text(
                        _user.username.trim().isEmpty
                            ? '?'
                            : _user.username
                                  .trim()
                                  .characters
                                  .first
                                  .toUpperCase(),
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _tabIndex,
              children: [
                DashboardTab(
                  username: _user.username,
                  ingredients: _ingredients,
                  onScan: _chooseImage,
                  onOpenIngredients: () => setState(() => _tabIndex = 1),
                  onOpenRecipes: () => setState(() => _tabIndex = 2),
                ),
                IngredientList(
                  ingredients: _ingredients,
                  onAdd: _addIngredient,
                  onEdit: _editIngredient,
                  onDelete: _deleteIngredient,
                ),
                RecipeSuggestions(
                  userId: _user.id,
                  ingredients: _ingredients,
                  onRecipeSaved: () {
                    setState(() => _savedRecipesRefreshToken++);
                  },
                ),
                SavedRecipesScreen(
                  userId: _user.id,
                  refreshToken: _savedRecipesRefreshToken,
                ),
              ],
            ),
      floatingActionButton: _tabIndex == 1
          ? FloatingActionButton.extended(
              onPressed: _addIngredient,
              icon: const Icon(Icons.add),
              label: const Text('Thêm nguyên liệu'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Trang chủ',
          ),
          NavigationDestination(
            icon: Icon(Icons.kitchen_outlined),
            selectedIcon: Icon(Icons.kitchen),
            label: 'Nguyên liệu',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu),
            label: 'Món ăn',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Đã lưu',
          ),
        ],
      ),
    );
  }
}

class _ImageSourceIcon extends StatelessWidget {
  const _ImageSourceIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFFE6F2E9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: const Color(0xFF20724D), size: 20),
    );
  }
}
