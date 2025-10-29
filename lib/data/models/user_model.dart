// lib/data/models/user_model.dart

// import 'package:mongo_dart/mongo_dart.dart'; // 👈 XÓA IMPORT NÀY

class UserModel {
  // 1. ID BÂY GIỜ LÀ STRING
  String id;
  String username;
  String email;
  String password;
  String? imageURL; // Giữ lại trường ảnh

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.password,
    this.imageURL,
  });

  // 2. Dùng 'fromJson' để đọc JSON từ API
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json["_id"] ?? '', // Lấy _id (là String) từ API
      username: json["username"] ?? 'Lỗi Username',
      email: json["email"] ?? 'Lỗi Email',
      // API thường không trả về password khi GET, nên có thể để rỗng
      password: json["password"] ?? '',
      imageURL: json["imageURL"], // Lấy link ảnh từ API
    );
  }

  // 3. Hàm tạo Map để GỬI ĐI API (Tạo mới)
  Map<String, dynamic> toMapForCreation() {
    return {
      // Không gửi ID khi tạo mới
      'username': username,
      'email': email,
      'password': password,
      'imageURL': imageURL, // Gửi link ảnh (có thể null)
    };
  }

  // 4. Hàm tạo Map để GỬI ĐI API (Cập nhật)
  Map<String, dynamic> toMapForUpdate() {
    return {
      // Không gửi ID khi cập nhật
      'username': username,
      'email': email,
      'password': password, // Gửi cả pass nếu muốn cho sửa pass
      'imageURL': imageURL,
    };
  }
}