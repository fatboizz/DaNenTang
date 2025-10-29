// image_server.js
const express = require('express');
const cors = require('cors');
const multer = require('multer');
const path = require('path');
const fs = require('fs');

const app = express();
const PORT = 3000; // Server ảnh sẽ chạy ở port 3000

// Middleware
app.use(cors()); // Cho phép Flutter gọi đến
app.use(express.json());

// --- Cấu hình Lưu trữ Ảnh ---
const UPLOADS_DIR = 'uploads';
// Tạo thư mục 'uploads' nếu chưa có
if (!fs.existsSync(UPLOADS_DIR)) {
  fs.mkdirSync(UPLOADS_DIR);
}

// Cấu hình Multer
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, UPLOADS_DIR); // Lưu vào thư mục 'uploads'
  },
  filename: (req, file, cb) => {
    // Tên file duy nhất: timestamp + tên gốc
    cb(null, Date.now() + path.extname(file.originalname));
  },
});
const upload = multer({ storage: storage });

// --- Endpoint để Upload Ảnh ---
// Flutter sẽ gọi POST đến /upload
app.post('/upload', upload.single('image'), (req, res) => {
  if (!req.file) {
    return res.status(400).json({ message: 'Vui lòng chọn 1 file ảnh' });
  }

  // Trả về URL để Flutter lưu vào MongoDB
  // QUAN TRỌNG: Dùng 'localhost' vì app Flutter chạy trên Windows
  const imageUrl = `http://localhost:${PORT}/${UPLOADS_DIR}/${req.file.filename}`;

  console.log(`Ảnh đã được lưu: ${imageUrl}`);
  res.status(200).json({
    message: 'Upload ảnh thành công',
    url: imageUrl,
  });
});

// --- Endpoint để Xem Ảnh ---
// Cho phép truy cập các file trong thư mục 'uploads' qua URL
app.use('/uploads', express.static(path.join(__dirname, UPLOADS_DIR)));

// --- Khởi chạy Server ---
app.listen(PORT, '0.0.0.0', () => {
  console.log(`🚀 Image Server đang chạy trên port ${PORT}`);
  console.log(`Thư mục lưu ảnh: ${path.join(__dirname, UPLOADS_DIR)}`);
});