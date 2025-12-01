// =============================================
// File: server.js
// Mô tả: Backend server cho ứng dụng Brew & Bite
// Sử dụng Express và mssql để kết nối với SQL Server
// =============================================

const express = require('express');
const bodyParser = require('body-parser');
const cors = require('cors');
const path = require('path');

// Import routes
const productsRouter = require('./routes/products');
const reportsRouter = require('./routes/reports');
const branchesRouter = require('./routes/branches');
const cartRouter = require('./routes/cart');
const authRouter = require('./routes/auth');
const voucherRouter = require('./routes/voucher');
const userRouter = require('./routes/user')
// const triggerDemoRouter = require('./routes/trigger-demo');

// Import db để khởi tạo kết nối - Kết nối được khởi tạo ngay khi dòng này chạy
require('./db');

// *** KHỐI CONFIG CŨ ĐÃ ĐƯỢC XÓA VÌ KHÔNG ĐƯỢC SỬ DỤNG ***

const app = express();
const PORT = process.env.PORT || 3001;

// Middleware
app.use(cors());
app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: true }));

// API routes
app.use('/api/products', productsRouter);
app.use('/api/reports', reportsRouter);
app.use('/api/branches', branchesRouter);
app.use('/api/cart', cartRouter);
app.use('/api/auth', authRouter);
app.use('/api/voucher', voucherRouter);
app.use('/api/user', userRouter);
// app.use('/api/trigger-demo', triggerDemoRouter);

// Frontend routes - Định nghĩa TRƯỚC static để tránh conflict
app.get('/', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'home.html'));
});

app.get('/products', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'index.html'));
});

app.get('/product-form', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'product-form.html'));
});

app.get('/products/manage', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'product-management.html'));
});

app.get('/reports', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'reports.html'));
});

app.get('/reports/sales', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'sales-report.html'));
});

app.get('/about', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'about.html'));
});

app.get('/branches', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'branches.html'));
});

app.get('/deals', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'deals.html'));
});

app.get('/cart', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'cart.html'));
});

app.get('/login', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'login.html'));
});

app.get('/profile', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'profile.html'));
});

// Static files - Đặt SAU routes để routes được ưu tiên
app.use(express.static('public'));

// =============================================
// START SERVER
// =============================================

app.listen(PORT, () => {
    console.log(`\n🚀 Server đang chạy tại http://localhost:${PORT}`);
    console.log('📄 Các trang:');
    console.log(`   - Trang chủ: http://localhost:${PORT}/`);
    console.log(`   - Hồ sơ cá nhân: http://localhost:${PORT}/profile`)
    console.log(`   - Danh sách sản phẩm: http://localhost:${PORT}/products`);
    console.log(`   - Quản lý sản phẩm: http://localhost:${PORT}/products/manage`);
    console.log(`   - Form thêm/sửa: http://localhost:${PORT}/product-form`);
    console.log(`   - Báo cáo: http://localhost:${PORT}/reports`);
    console.log(`   - Báo cáo doanh thu: http://localhost:${PORT}/reports/sales`);
    console.log(`   - Chi nhánh: http://localhost:${PORT}/branches`);
    console.log(`   - Ưu đãi: http://localhost:${PORT}/deals`);
    console.log(`   - Giỏ hàng: http://localhost:${PORT}/cart`);
    console.log(`   - Về chúng tôi: http://localhost:${PORT}/about\n`);
});

// Xử lý lỗi khi đóng ứng dụng
process.on('SIGINT', async () => {
    console.log('\n👋 Đang dừng server...');
    process.exit(0);
});