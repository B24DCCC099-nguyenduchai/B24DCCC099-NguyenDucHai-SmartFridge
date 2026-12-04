import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/app_database.dart';
import '../models.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({
    super.key,
    required this.user,
    required this.onProfileUpdated,
    required this.onSignOut,
  });

  final UserAccount user;
  final ValueChanged<UserAccount> onProfileUpdated;
  final VoidCallback onSignOut;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late UserAccount _user;
  UserStats? _stats;
  String? _statsError;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final stats = await AppDatabase.instance.getUserStats(_user.id);
      if (mounted) setState(() => _stats = stats);
    } catch (error) {
      if (mounted) {
        setState(() => _statsError = 'Không thể tải thống kê: $error');
      }
    }
  }

  Future<void> _editProfile() async {
    final edit = await showDialog<_ProfileEdit>(
      context: context,
      builder: (_) => _EditProfileDialog(user: _user),
    );
    if (edit == null) return;

    try {
      final updated = await AppDatabase.instance.updateProfile(
        userId: _user.id,
        username: edit.username,
        avatarBytes: edit.avatarBytes,
      );
      if (mounted) {
        setState(() => _user = updated);
        widget.onProfileUpdated(updated);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể cập nhật tài khoản: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF20724D);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Quay lại',
          onPressed: () => Navigator.of(context).pop(_user),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(
          'Tài khoản',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Center(
              child: Column(
                children: [
                  _UserAvatar(user: _user, radius: 38),
                  const SizedBox(height: 8),
                  Text(
                    _user.username,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _user.email,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_statsError != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_statsError!),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.kitchen_outlined,
                      count: _stats?.ingredientCount,
                      label: 'Nguyên liệu',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.bookmark_border,
                      count: _stats?.savedRecipeCount,
                      label: 'Công thức đã lưu',
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    _ProfileInfoRow(
                      icon: Icons.person_outline,
                      label: 'Tên người dùng',
                      value: _user.username,
                    ),
                    const Divider(height: 1),
                    _ProfileInfoRow(
                      icon: Icons.mail_outline,
                      label: 'Email',
                      value: _user.email,
                    ),
                    const Divider(height: 1),
                    const _ProfileInfoRow(
                      icon: Icons.lock_outline,
                      label: 'Mật khẩu',
                      value: '••••••••',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _editProfile,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Chỉnh sửa'),
              style: OutlinedButton.styleFrom(
                foregroundColor: green,
                side: const BorderSide(color: green),
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: widget.onSignOut,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB9473D),
                side: const BorderSide(color: Color(0xFFE9BDB8)),
                backgroundColor: Colors.white,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Đăng xuất',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.user});

  final UserAccount user;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _username;
  final _picker = ImagePicker();
  Uint8List? _avatarBytes;

  @override
  void initState() {
    super.initState();
    _username = TextEditingController(text: widget.user.username);
    _avatarBytes = widget.user.avatarBytes;
  }

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 512,
        maxHeight: 512,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
        _showMessage('Ảnh không hợp lệ hoặc lớn hơn 10 MB.');
        return;
      }
      if (mounted) setState(() => _avatarBytes = bytes);
    } catch (error) {
      _showMessage('Không thể chọn ảnh đại diện: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context)
        .pop(_ProfileEdit(username: _username.text, avatarBytes: _avatarBytes));
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF10B981);
    return AlertDialog(
      backgroundColor: const Color(0xFFE8EEE6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: const Text('Chỉnh sửa'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _UserAvatar(
              user: UserAccount(
                id: widget.user.id,
                username: _username.text.trim().isEmpty
                    ? widget.user.username
                    : _username.text.trim(),
                email: widget.user.email,
                avatarBytes: _avatarBytes,
              ),
              radius: 42,
              color: green,
            ),
            TextButton.icon(
              onPressed: _pickAvatar,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Tải ảnh lên từ máy'),
              style: TextButton.styleFrom(foregroundColor: green),
            ),
            TextFormField(
              controller: _username,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Tên hiển thị',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Vui lòng nhập tên hiển thị.'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(
            backgroundColor: green,
            foregroundColor: Colors.white,
          ),
          child: const Text('Lưu thay đổi'),
        ),
      ],
    );
  }
}

class _ProfileEdit {
  const _ProfileEdit({required this.username, required this.avatarBytes});

  final String username;
  final Uint8List? avatarBytes;
}

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({
    required this.user,
    required this.radius,
    this.color = const Color(0xFF20724D),
  });

  final UserAccount user;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: color,
    foregroundImage: user.avatarBytes == null
        ? null
        : MemoryImage(user.avatarBytes!),
    child: user.avatarBytes == null
        ? Text(
            user.username.trim().isEmpty
                ? '?'
                : user.username.trim().characters.first.toUpperCase(),
            style: TextStyle(
              color: Colors.white,
              fontSize: radius,
              fontWeight: FontWeight.w700,
            ),
          )
        : null,
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.count,
    required this.label,
  });

  final IconData icon;
  final int? count;
  final String label;

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: Column(
        children: [
          Text(
            count?.toString() ?? '…',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13, color: const Color(0xFF65716A)),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade700),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        Icon(icon, size: 17, color: const Color(0xFF20724D)),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
