// lib/presentation/screens/admin/add_edit_user_screen.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
// Thay 'danentang' bằng tên thư mục dự án của bạn (chứa lib)
import 'package:danentang/data/models/user_model.dart';
import 'package:danentang/services/api_service.dart'; // 👈 Sửa import

class AddEditUserScreen extends StatefulWidget {
  final UserModel? user;

  const AddEditUserScreen({Key? key, this.user}) : super(key: key);
  @override
  _AddEditUserScreenState createState() => _AddEditUserScreenState();
}

class _AddEditUserScreenState extends State<AddEditUserScreen> {
  // (Controllers, initState, dispose, _pickImage, _saveUser GIỮ NGUYÊN)
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _usernameController;
  late TextEditingController _emailController;
  late TextEditingController _passwordController;
  bool _isLoading = false;
  bool get _isEditMode => widget.user != null;
  XFile? _selectedImageXFile;
  Uint8List? _selectedImageBytes;
  String? _existingImageURL;
  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.user?.username);
    _emailController = TextEditingController(text: widget.user?.email);
    _passwordController = TextEditingController(text: widget.user?.password);
    _existingImageURL = widget.user?.imageURL;
  }
  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    try {
      final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _selectedImageXFile = pickedFile;
          _selectedImageBytes = bytes;
          _existingImageURL = null; // Bỏ ảnh cũ
        });
      }
    } catch (e) {  if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi chọn ảnh: $e'))); }
  }
  Future<void> _saveUser() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isLoading = true; });
    try {
      String? imageURL = _existingImageURL;
      if (_selectedImageXFile != null) {
        imageURL = await ApiService.uploadImage(_selectedImageXFile!);
      }
      final userData = {
        'username': _usernameController.text,
        'email': _emailController.text,
        'password': _passwordController.text,
        'imageURL': imageURL,
      };
      if (_isEditMode) {
        await ApiService.updateUser(widget.user!.id, userData);
      } else {
        await ApiService.createUser(userData);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi khi lưu: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditMode ? 'Sửa Người dùng' : 'Thêm Người dùng')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // UI Phần Ảnh
              GestureDetector(
                onTap: _pickImage,
                child: _buildImagePreview(),
              ),
              const SizedBox(height: 12),
              // ‼️ SỬA LỖI Ở ĐÂY: Thêm label ‼️
              ElevatedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.image_search),
                label: const Text('Chọn ảnh đại diện'), // 👈 Thêm label
                style: ElevatedButton.styleFrom(backgroundColor: Colors.grey.shade200, foregroundColor: Colors.black87),
              ),
              const SizedBox(height: 30),
              // --- Hết UI Phần Ảnh ---

              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(labelText: 'Username'),
                validator: (v) => (v == null || v.isEmpty) ? 'Không được để trống' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v == null || v.isEmpty || !v.contains('@')) ? 'Email không hợp lệ' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                validator: (v) => (v == null || v.isEmpty) ? 'Không được để trống' : null,
              ),
              const SizedBox(height: 32),

              _isLoading
                  ? const CircularProgressIndicator()
              // ‼️ SỬA LỖI Ở ĐÂY: Thêm child ‼️
                  : ElevatedButton(
                onPressed: _saveUser,
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                child: const Text('Lưu lại'), // 👈 Thêm child
              ),
            ],
          ),
        ),
      ),
    );
  }

  // (Hàm _buildImagePreview giữ nguyên)
  Widget _buildImagePreview() {
    ImageProvider? imageProvider;
    if (_selectedImageBytes != null) {
      imageProvider = MemoryImage(_selectedImageBytes!); // 👈 Từ bytes
    } else if (_existingImageURL != null && _existingImageURL!.isNotEmpty) {
      imageProvider = NetworkImage(_existingImageURL!); // 👈 Từ URL
    }
    return CircleAvatar(
      radius: 60,
      backgroundColor: Colors.grey.shade300,
      backgroundImage: imageProvider,
      child: imageProvider == null ? const Icon(Icons.person_add_alt_1, size: 60, color: Colors.grey) : null,
    );
  }
}