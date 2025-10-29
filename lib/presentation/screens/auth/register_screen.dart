// lib/presentation/screens/auth/register_screen.dart
import 'dart:typed_data'; // Cần cho Web Upload
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
// Thay 'danentang' bằng tên thư mục dự án của bạn (chứa lib)
import 'package:danentang/services/api_service.dart'; // 👈 Sửa import

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;

  // Lưu XFile thay vì File cho Web compatibility
  XFile? _selectedImageXFile;
  // Biến để lưu ảnh dưới dạng bytes cho preview trên Web
  Uint8List? _selectedImageBytes;

  @override
  void dispose() { /* ... (giữ nguyên controllers.dispose()) ... */ }

  // Sửa hàm chọn ảnh để dùng XFile và đọc bytes
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    try {
      final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes(); // Đọc bytes
        setState(() {
          _selectedImageXFile = pickedFile;
          _selectedImageBytes = bytes; // Lưu bytes để hiển thị preview
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi chọn ảnh: $e')));
    }
  }

  // Sửa hàm đăng ký để gọi ApiService
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passwordController.text != _confirmPasswordController.text) { /* ... (báo lỗi khớp pass) ... */ return; }
    setState(() { _isLoading = true; });

    try {
      String? imageURL;
      // Upload ảnh NẾU đã chọn (dùng XFile)
      if (_selectedImageXFile != null) {
        imageURL = await ApiService.uploadImage(_selectedImageXFile!); // 👈 Gọi ApiService
      }

      final userData = {
        'username': _usernameController.text,
        'email': _emailController.text,
        'password': _passwordController.text,
        'imageURL': imageURL,
      };

      // Gọi ApiService.createUser
      await ApiService.createUser(userData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đăng ký thành công! Vui lòng đăng nhập.')));
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi khi đăng ký: $e')));
      }
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký tài khoản')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const Text('Tạo tài khoản mới', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.indigo)),
                const SizedBox(height: 30),

                // UI Phần Ảnh (Dùng _selectedImageBytes cho preview)
                GestureDetector(
                  onTap: _pickImage,
                  child: CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.grey.shade300,
                    backgroundImage: _selectedImageBytes != null ? MemoryImage(_selectedImageBytes!) : null, // 👈 Hiển thị từ bytes
                    child: _selectedImageBytes == null
                        ? const Icon(Icons.add_a_photo, size: 50, color: Colors.grey)
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.image_search),
                  label: const Text('Chọn ảnh đại diện'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.grey.shade200, foregroundColor: Colors.black87),
                ),
                const SizedBox(height: 30),
                // --- Hết UI Phần Ảnh ---

                TextFormField(
                  controller: _usernameController,
                  decoration: const InputDecoration(labelText: 'Tên người dùng'),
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
                  decoration: const InputDecoration(labelText: 'Mật khẩu'),
                  obscureText: true,
                  validator: (v) => (v == null || v.isEmpty) ? 'Không được để trống' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmPasswordController,
                  decoration: const InputDecoration(labelText: 'Xác nhận mật khẩu'),
                  obscureText: true,
                  validator: (v) => (v == null || v.isEmpty) ? 'Không được để trống' : null,
                ),
                const SizedBox(height: 30),
                _isLoading
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                  onPressed: _register,
                  child: const Text('Đăng ký'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}