// lib/data/repositories/user_repository.dart

import 'dart:convert'; // Cho json.decode
import 'dart:io';
import 'package:mongo_dart/mongo_dart.dart';
import 'package:http/http.dart' as http; // Cho upload ảnh
// Thay 'danentang' bằng tên thư mục dự án của bạn (chứa lib)
import 'package:danentang/data/models/user_model.dart';

class UserRepository {

  // Kết nối MongoDB local, CSDL 'DaNenTang_DB'
  static const String _connectionString =
      'mongodb://localhost:27017/DaNenTang_DB?retryWrites=true&w=majority';

  static Db? _db;
  static DbCollection? _userCollection; // Collection 'users'

  // Hàm kết nối
  static Future<void> connect() async {
    if (_db != null && _db!.isConnected) return;
    try {
      _db = await Db.create(_connectionString);
      await _db!.open();
      _userCollection = _db!.collection('users');
      print('✅ Kết nối MongoDB (DaNenTang_DB) trực tiếp thành công!');
    } catch (e) {
      print('❌ Lỗi kết nối MongoDB: $e');
      rethrow;
    }
  }

  // Hàm helper
  static DbCollection _getUsersCollection() {
    if (_userCollection == null || _db == null || !_db!.isConnected) {
      print('⚠️ Kết nối bị mất, đang thử kết nối lại...');
      connect(); // Thử kết nối lại (cần xử lý lỗi tốt hơn trong app thật)
      if (_userCollection == null || _db == null || !_db!.isConnected) {
        throw Exception('Không thể kết nối lại MongoDB.');
      }
    }
    return _userCollection!;
  }

  // Đăng nhập
  static Future<bool> login(String email, String password) async {
    try {
      final users = _getUsersCollection();
      final user = await users.findOne(
        where.eq('email', email).eq('password', password),
      );
      return user != null;
    } catch (e) {
      print('❌ Lỗi đăng nhập: $e');
      return false;
    }
  }

  // Lấy tất cả user
  static Future<List<UserModel>> getUsers() async {
    try {
      final users = _getUsersCollection();
      final userMaps = await users.find().toList();
      return userMaps.map((map) => UserModel.fromMap(map)).toList();
    } catch (e) {
      print('❌ Lỗi lấy users: $e');
      return [];
    }
  }

  // ✅ Thêm user — Tự tạo ObjectId ở client
  static Future<bool> createUser(Map<String, dynamic> userData) async {
    try {
      final users = _getUsersCollection();

      // Tạo bản sao có thể chỉnh sửa và thêm ObjectId
      userData = Map<String, dynamic>.from(userData);
      userData['_id'] = ObjectId(); // Tự tạo ID ở client

      print('➡ Thêm user: $userData');
      final result = await users.insertOne(userData);

      if (result.isSuccess) {
        print('✅ Thêm user thành công!');
        return true;
      } else {
        print('❌ Insert thất bại: ${result.errmsg}');
        return false;
      }
    } catch (e, stack) {
      print('❌ Lỗi tạo user: $e');
      print(stack);
      return false;
    }
  }

  // Sửa user (Nhận ObjectId, xóa _id khỏi payload)
  static Future<bool> updateUser(ObjectId id, Map<String, dynamic> userData) async {
    try {
      final users = _getUsersCollection();

      // Đảm bảo không gửi _id khi cập nhật
      userData = Map<String, dynamic>.from(userData); // Tạo bản sao
      userData.remove('_id');

      print('➡ Cập nhật user $id: $userData');
      await users.update(
        where.id(id),
        {'\$set': userData}, // Chỉ cập nhật các trường được cung cấp
      );
      print('✅ Cập nhật user thành công!');
      return true;
    } catch (e) {
      print('❌ Lỗi cập nhật user: $e');
      return false;
    }
  }

  // Xóa user (Nhận ObjectId)
  static Future<bool> deleteUser(ObjectId id) async {
    try {
      final users = _getUsersCollection();
      print('➡ Xóa user: $id');
      await users.remove(where.id(id));
      print('✅ Xóa user thành công!');
      return true;
    } catch (e) {
      print('❌ Lỗi xóa user: $e');
      return false;
    }
  }

  // Upload Ảnh lên Node.js server (localhost:3000)
  static Future<String> uploadImage(File imageFile) async {
    const String uploadURL = 'http://localhost:3000/upload';

    try {
      var request = http.MultipartRequest('POST', Uri.parse(uploadURL));
      request.files.add(
        await http.MultipartFile.fromPath(
          'image', // Field name phải khớp với server Node.js
          imageFile.path,
        ),
      );

      print('Đang tải ảnh lên ${Uri.parse(uploadURL)}...');
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final imageUrl = data['url'];
        print('✅ Upload thành công, URL: $imageUrl');
        return imageUrl;
      } else {
        print('❌ Upload thất bại: ${response.statusCode} - ${response.body}');
        throw Exception('Upload ảnh thất bại: ${response.reasonPhrase}');
      }
    } catch (e) {
      print('❌ Lỗi khi upload ảnh: $e');
      rethrow; // Ném lại lỗi để UI xử lý
    }
  }
}