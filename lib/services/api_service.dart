// lib/services/api_service.dart

import 'dart:convert';
import 'dart:typed_data'; // Cần cho Web Upload
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart'; // Cần cho Web Upload
// Thay 'danentang' bằng tên thư mục dự án của bạn (chứa lib)
import 'package:danentang/data/models/user_model.dart';

class ApiService {

  // ‼️ DÙNG 'localhost' VÌ WEB APP VÀ BACKEND CHẠY CÙNG MÁY ‼️
  static const String _baseUrl = 'http://localhost:3000/api';

  static final Map<String, String> _headers = {
    'Content-Type': 'application/json; charset=UTF-8',
    // Thêm các header khác nếu backend yêu cầu (ví dụ: token xác thực)
  };

  // 1. Đăng nhập
  static Future<bool> login(String email, String password) async {
    final url = Uri.parse('$_baseUrl/auth/login');
    try {
      print('➡ Gọi API Login: $url');
      final response = await http.post(url, headers: _headers, body: jsonEncode({'email': email, 'password': password}));
      print('⬅ API Login Response: ${response.statusCode}');
      return response.statusCode == 200;
    } catch (e) { print('❌ Lỗi đăng nhập API: $e'); return false; }
  }

  // 2. Lấy tất cả người dùng
  static Future<List<UserModel>> getUsers() async {
    final url = Uri.parse('$_baseUrl/users');
    try {
      print('➡ Gọi API GetUsers: $url');
      final response = await http.get(url, headers: _headers); // Thêm header nếu cần
      print('⬅ API GetUsers Response: ${response.statusCode}');
      if (response.statusCode == 200) {
        final List<dynamic> jsonData = json.decode(response.body);
        return jsonData.map((json) => UserModel.fromJson(json)).toList();
      } else { throw Exception('Lỗi tải users: ${response.reasonPhrase}'); }
    } catch (e) { print('❌ Lỗi getUsers API: $e'); rethrow; }
  }

  // 3. Thêm người dùng mới (Đăng ký / Thêm)
  static Future<UserModel> createUser(Map<String, dynamic> userData) async {
    final url = Uri.parse('$_baseUrl/users');
    try {
      print('➡ Gọi API CreateUser: $url with data $userData');
      final response = await http.post(url, headers: _headers, body: jsonEncode(userData));
      print('⬅ API CreateUser Response: ${response.statusCode}');
      if (response.statusCode == 201) { return UserModel.fromJson(json.decode(response.body)); }
      else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Lỗi tạo user: ${response.reasonPhrase}');
      }
    } catch (e) { print('❌ Lỗi createUser API: $e'); rethrow; }
  }

  // 4. Sửa người dùng (ID là String)
  static Future<UserModel> updateUser(String id, Map<String, dynamic> userData) async {
    final url = Uri.parse('$_baseUrl/users/$id');
    try {
      userData = Map<String, dynamic>.from(userData);
      userData.remove('_id'); // Đảm bảo không gửi _id
      print('➡ Gọi API UpdateUser: $url with data $userData');
      final response = await http.put(url, headers: _headers, body: jsonEncode(userData));
      print('⬅ API UpdateUser Response: ${response.statusCode}');
      if (response.statusCode == 200) { return UserModel.fromJson(json.decode(response.body)); }
      else { throw Exception('Lỗi cập nhật user: ${response.reasonPhrase}'); }
    } catch (e) { print('❌ Lỗi updateUser API: $e'); rethrow; }
  }

  // 5. Xóa người dùng (ID là String)
  static Future<void> deleteUser(String id) async {
    final url = Uri.parse('$_baseUrl/users/$id');
    try {
      print('➡ Gọi API DeleteUser: $url');
      final response = await http.delete(url, headers: _headers); // Thêm header nếu cần
      print('⬅ API DeleteUser Response: ${response.statusCode}');
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Lỗi xóa user: ${response.reasonPhrase}');
      }
    } catch (e) { print('❌ Lỗi deleteUser API: $e'); rethrow; }
  }

  // 6. Tải ảnh lên (gọi endpoint /api/upload của Node.js)
  // Sử dụng XFile từ image_picker cho Web compatibility
  static Future<String> uploadImage(XFile imageXFile) async {
    final url = Uri.parse('$_baseUrl/upload');
    try {
      var request = http.MultipartRequest('POST', url);

      // Đọc dữ liệu ảnh dưới dạng bytes (cần thiết cho web)
      final Uint8List data = await imageXFile.readAsBytes();

      // Tạo multipart file từ bytes
      request.files.add(
          http.MultipartFile.fromBytes(
            'image', // Field name khớp với Node.js: upload.single('image')
            data,
            filename: imageXFile.name, // Lấy tên file gốc
          )
      );

      print('Đang tải ảnh lên ${url}...');
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final imageUrl = responseData['url'];
        print('✅ Upload thành công, URL: $imageUrl');
        return imageUrl;
      } else {
        print('❌ Upload thất bại: ${response.statusCode} - ${response.body}');
        throw Exception('Upload ảnh thất bại: ${response.reasonPhrase}');
      }
    } catch (e) { print('❌ Lỗi khi upload ảnh API: $e'); rethrow; }
  }
}