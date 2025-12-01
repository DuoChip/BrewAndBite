// File: db.js
var sql = require('mssql');
require('dotenv').config();

// --- LOG KIỂM TRA GIÁ TRỊ (Xóa sau khi fix xong) ---
console.log('--- DB CONFIG CHECK ---');
console.log('User:', process.env.DB_USER); 
console.log('Server:', process.env.DB_SERVER);
console.log('-----------------------');

const config = {
    user: process.env.DB_USER || '',
    password: process.env.DB_PASSWORD || '',
    // CÁCH 1: Dùng instance name (cần SQL Server Browser chạy)
    // Thử các format sau theo thứ tự nếu gặp lỗi:
    // - 'localhost\\SQLEXPRESS01' (thường hoạt động tốt nhất)
    // - '(local)\\SQLEXPRESS01'
    // - 'LAPTOP-IN10G1MK\\SQLEXPRESS01' (tên máy tính của bạn)
    server: process.env.DB_SERVER || 'localhost',
    database: process.env.DB_NAME || 'BrewAndBite',
    
    options: {
        encrypt: true, 
        trustServerCertificate: true, // Azure SQL bắt buộc encrypt: true
        enableArithAbort: true
    },
    pool: {
        max: 10,
        min: 0,
        idleTimeoutMillis: 30000
    }
};

const poolPromise = new sql.ConnectionPool(config)
    .connect()
    .then(pool => {
        console.log('✅ Đã kết nối thành công với Azure SQL Database');
        return pool;
    })
    .catch(err => {
        console.error('❌ Lỗi kết nối database:', err.message);
        // In chi tiết config nếu lỗi (nhớ che pass khi chụp ảnh)
        console.error('   User đang thử kết nối:', config.user); 
        // throw err; // Tạm thời comment dòng này để server không crash, dễ debug
    });

module.exports = {
    sql,
    poolPromise
};