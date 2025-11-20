// =============================================
// File: db.js
// Mô tả: Module kết nối database chung
// =============================================

const sql = require('mssql');
require('dotenv').config();

// Cấu hình kết nối - Thử các cách khác nhau nếu gặp lỗi "Port not found"
const config = {
    user: process.env.DB_USER || 'thvi',
    password: process.env.DB_PASSWORD || '120505',
    // CÁCH 1: Dùng instance name (cần SQL Server Browser chạy)
    // Thử các format sau theo thứ tự nếu gặp lỗi:
    // - 'localhost\\SQLEXPRESS01' (thường hoạt động tốt nhất)
    // - '(local)\\SQLEXPRESS01'
    // - 'LAPTOP-IN10G1MK\\SQLEXPRESS01' (tên máy tính của bạn)
    server: process.env.DB_SERVER || 'localhost\\SQLEXPRESS01',
    database: process.env.DB_NAME || 'BrewAndBite',
    options: {
        encrypt: false,
        trustServerCertificate: true,
        enableArithAbort: true,
        instanceName: process.env.DB_INSTANCE || 'SQLEXPRESS01'
    },
    pool: {
        max: 10,
        min: 0,
        idleTimeoutMillis: 30000
    }
};

// CÁCH 2: Nếu CÁCH 1 không được, comment phần trên và uncomment phần dưới
// (Dùng port trực tiếp - cần tìm port của instance trước)
/*
const config = {
    user: process.env.DB_USER || 'thvi',
    password: process.env.DB_PASSWORD || '120505',
    server: 'localhost',  // CHỈ localhost
    port: 49152,  // ← Thay bằng port thực tế của instance (tìm trong SQL Server Configuration Manager)
    database: process.env.DB_NAME || 'BrewAndBite',
    options: {
        encrypt: false,
        trustServerCertificate: true,
        enableArithAbort: true
        // KHÔNG có instanceName khi dùng port
    },
    pool: {
        max: 10,
        min: 0,
        idleTimeoutMillis: 30000
    }
};
*/

// Tạo connection pool
const poolPromise = new sql.ConnectionPool(config)
    .connect()
    .then(pool => {
        console.log('✅ Đã kết nối thành công với SQL Server');
        return pool;
    })
    .catch(err => {
        console.error('❌ Lỗi kết nối database:', err.message);
        throw err;
    });

module.exports = {
    sql,
    poolPromise
};

