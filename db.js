// File: db.js
var sql = require('mssql');
require('dotenv').config();

// --- LOG KIỂM TRA GIÁ TRỊ (Xóa sau khi fix xong) ---
console.log('--- DB CONFIG CHECK ---');
console.log('User:', process.env.DB_USER); 
console.log('Server:', process.env.DB_SERVER);
console.log('-----------------------');

const config = {
    // Ưu tiên lấy từ .env, nếu không có thì lấy chuỗi cứng (nhưng phải đúng tên user, ko dùng email)
    user: process.env.DB_USER || 'CloudSA4ab5e19f', 
    password: process.env.DB_PASSWORD || 'Duoc2005',
    server: process.env.DB_SERVER || 'duoc25.database.windows.net',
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