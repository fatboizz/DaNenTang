// lib/presentation/screens/admin/user_list_screen.dart
import 'package:flutter/material.dart';
// import 'package:mongo_dart/mongo_dart.dart' show ObjectId; // 👈 KHÔNG CẦN NỮA
// Thay 'danentang' bằng tên thư mục dự án của bạn (chứa lib)
import 'package:danentang/services/api_service.dart'; // 👈 Sửa import
import 'package:danentang/data/models/user_model.dart';
import 'package:danentang/presentation/screens/admin/add_edit_user_screen.dart';
import 'package:danentang/presentation/screens/auth/login_screen.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({Key? key}) : super(key: key);
  @override
  _UserListScreenState createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  late Future<List<UserModel>> _usersFuture;

  @override
  void initState() { super.initState(); _loadUsers(); }

  Future<void> _loadUsers() async {
    _usersFuture = ApiService.getUsers(); // 👈 Gọi ApiService
    if (mounted) setState(() {});
  }

  // ‼️ SỬA LỖI HÀM NÀY ‼️
  void _deleteUser(String userId) async { // 👈 Nhận String
    // Hiển thị dialog xác nhận
    bool? confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      // ‼️ Sửa lỗi 'builder' ‼️
      builder: (BuildContext dialogContext) {
        return AlertDialog( // 👈 Trả về AlertDialog
          title: const Text('Xác nhận xóa'),
          content: const Text('Bạn có chắc chắn muốn xóa người dùng này? Thao tác này không thể hoàn tác.'),
          actions: <Widget>[
            TextButton(
              child: const Text('Hủy'),
              onPressed: () {
                Navigator.of(dialogContext).pop(false); // Trả về false
              },
            ),
            TextButton(
              child: const Text('Xóa', style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(dialogContext).pop(true); // Trả về true
              },
            ),
          ],
        ); // Kết thúc AlertDialog
      }, // Kết thúc builder
    ); // Kết thúc showDialog

    if (confirm == true) {
      try {
        await ApiService.deleteUser(userId); // 👈 Gọi ApiService
        if (mounted) {
          _loadUsers();
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Xóa người dùng thành công'), backgroundColor: Colors.green));
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi khi xóa: $e'), backgroundColor: Colors.red));
      }
    }
  }

  void _navigateToAddEditScreen([UserModel? user]) async {
    final result = await Navigator.of(context).push(MaterialPageRoute(builder: (context) => AddEditUserScreen(user: user)));
    if (result == true) _loadUsers();
  }
  void _logout() {
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (context) => const LoginScreen()), (Route<dynamic> route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar( title: const Text('Quản lý Người dùng'), actions: [IconButton(icon: const Icon(Icons.logout), onPressed: _logout, tooltip: 'Đăng xuất')], ),
      body: RefreshIndicator(
        onRefresh: _loadUsers,
        child: FutureBuilder<List<UserModel>>(
          future: _usersFuture,
          builder: (context, snapshot) {
            // (Phần logic waiting/error/empty giữ nguyên)
            if (snapshot.connectionState == ConnectionState.waiting) { return const Center(child: CircularProgressIndicator()); }
            if (snapshot.hasError) { return Center(child: Padding(padding: const EdgeInsets.all(16.0), child: Text('Lỗi tải dữ liệu: ${snapshot.error}\n\nVui lòng thử kéo xuống để tải lại.', textAlign: TextAlign.center))); }
            if (!snapshot.hasData || snapshot.data!.isEmpty) { return const Center(child: Text('Không có người dùng nào. Kéo xuống để thử lại.')); }

            final users = snapshot.data!;
            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              itemCount: users.length,
              itemBuilder: (context, index) {
                final user = users[index];

                Widget leadingAvatar = CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.indigo.shade100,
                  backgroundImage: (user.imageURL != null && user.imageURL!.isNotEmpty) ? NetworkImage(user.imageURL!) : null,
                  child: (user.imageURL == null || user.imageURL!.isEmpty) ? Text( user.username.isNotEmpty ? user.username[0].toUpperCase() : '?', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo),) : null,
                );

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  child: ListTile(
                    leading: leadingAvatar,
                    title: Text(user.username, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    subtitle: Text(user.email, style: TextStyle(color: Colors.grey.shade600)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton( icon: const Icon(Icons.edit, color: Colors.blueAccent), onPressed: () => _navigateToAddEditScreen(user), tooltip: 'Sửa', splashRadius: 20, ),
                        IconButton( icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => _deleteUser(user.id), tooltip: 'Xóa', splashRadius: 20, ), // Truyền String ID
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      // ‼️ SỬA LỖI Ở ĐÂY: Thêm onPressed ‼️
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAddEditScreen(), // 👈 Thêm hàm gọi
        child: const Icon(Icons.add),
        tooltip: 'Thêm người dùng',
      ),
    );
  }
}