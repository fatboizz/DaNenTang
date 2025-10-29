// DaNenTang-Backend/server.js
const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');
const multer = require('multer');
const path = require('path');
const fs = require('fs');

const app = express();
const PORT = 3000; // Backend sẽ chạy ở port 3000

// --- Middleware ---
app.use(cors()); // Rất quan trọng cho web app
app.use(express.json());

// --- Cấu hình Lưu trữ Ảnh ---
const UPLOADS_DIR = 'uploads';
if (!fs.existsSync(UPLOADS_DIR)) fs.mkdirSync(UPLOADS_DIR);

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, UPLOADS_DIR),
  filename: (req, file, cb) => cb(null, Date.now() + path.extname(file.originalname)),
});
const upload = multer({ storage: storage });

// Cho phép truy cập ảnh qua URL
// Ví dụ: http://localhost:3000/uploads/ten_anh.jpg
app.use('/uploads', express.static(path.join(__dirname, UPLOADS_DIR)));

// --- Kết nối MongoDB ---
// Kết nối đến CSDL 'DaNenTang_DB' trên máy local
const MONGO_URI = 'mongodb://localhost:27017/DaNenTang_DB?retryWrites=true&w=majority';
mongoose.connect(MONGO_URI)
  .then(() => console.log('✅ Backend đã kết nối MongoDB (DaNenTang_DB)!'))
  .catch((err) => console.error('❌ Lỗi kết nối MongoDB:', err));

// --- Định nghĩa Model (khớp với Flutter) ---
const UserSchema = new mongoose.Schema({
  username: { type: String, required: true },
  email: { type: String, required: true, unique: true },
  password: { type: String, required: true },
  imageURL: { type: String, required: false }, // Trường lưu link ảnh
});
const UserModel = mongoose.model('User', UserSchema);

// --- Định nghĩa API Endpoints ---
const API_PREFIX = '/api';

// 1. Đăng nhập
app.post(`${API_PREFIX}/auth/login`, async (req, res) => {
  try {
    const { email, password } = req.body;
    // Lưu ý: So sánh mật khẩu plaintext - KHÔNG AN TOÀN
    const user = await UserModel.findOne({ email: email, password: password });
    if (user) {
      res.status(200).json({ message: 'Đăng nhập thành công', user: user });
    } else {
      res.status(401).json({ message: 'Email hoặc mật khẩu không đúng' });
    }
  } catch (err) { res.status(500).json({ message: err.message }); }
});

// 2. Lấy tất cả user
app.get(`${API_PREFIX}/users`, async (req, res) => {
  try {
    const users = await UserModel.find();
    res.status(200).json(users);
  } catch (err) { res.status(500).json({ message: err.message }); }
});

// 3. Tạo user mới (Đăng ký / Thêm)
app.post(`${API_PREFIX}/users`, async (req, res) => {
  try {
    // Không cần tự tạo _id ở đây, MongoDB sẽ làm
    const newUser = new UserModel(req.body);
    const savedUser = await newUser.save();
    res.status(201).json(savedUser);
  } catch (err) {
    // Xử lý lỗi trùng email
    if (err.code === 11000) {
       return res.status(400).json({ message: 'Email đã tồn tại.' });
    }
    res.status(400).json({ message: err.message });
  }
});

// 4. Sửa user
app.put(`${API_PREFIX}/users/:id`, async (req, res) => {
  try {
    const { id } = req.params;
    // Loại bỏ _id khỏi payload để tránh lỗi immutable
    const updateData = { ...req.body };
    delete updateData._id;

    const updatedUser = await UserModel.findByIdAndUpdate(id, updateData, { new: true });
    if (!updatedUser) return res.status(404).json({ message: 'Không tìm thấy user' });
    res.status(200).json(updatedUser);
  } catch (err) { res.status(400).json({ message: err.message }); }
});

// 5. Xóa user
app.delete(`${API_PREFIX}/users/:id`, async (req, res) => {
  try {
    const { id } = req.params;
    const deletedUser = await UserModel.findByIdAndDelete(id);
    if (!deletedUser) return res.status(404).json({ message: 'Không tìm thấy user' });
    res.status(200).json({ message: 'Xóa user thành công' });
  } catch (err) { res.status(500).json({ message: err.message }); }
});

// 6. Upload ảnh
app.post(`${API_PREFIX}/upload`, upload.single('image'), (req, res) => {
  if (!req.file) return res.status(400).json({ message: 'Vui lòng chọn 1 file ảnh' });

  // Trả về URL localhost để Flutter Web App lưu
  const imageUrl = `http://localhost:${PORT}/${UPLOADS_DIR}/${req.file.filename}`;

  console.log(`Ảnh đã được lưu: ${imageUrl}`);
  res.status(200).json({ message: 'Upload ảnh thành công', url: imageUrl });
});

// --- Khởi chạy Server ---
app.listen(PORT, '0.0.0.0', () => {
  console.log(`🚀 Full Backend Server đang chạy trên port ${PORT}`);
});