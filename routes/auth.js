const express = require('express');
const router = express.Router();
const { poolPromise, sql } = require('../db');

const sanitize = (value = '') => (typeof value === 'string' ? value.trim() : '');

router.post('/login', async (req, res) => {
    const email = sanitize(req.body.email).toLowerCase();
    const password = sanitize(req.body.password);

    if (!email || !password) {
        return res.status(400).json({ success: false, message: 'Vui lòng nhập email và mật khẩu' });
    }

    try {
        const pool = await poolPromise;
        
        // Gọi SP
        const result = await pool.request()
            .input('email', sql.NVarChar(150), email)
            .input('password', sql.NVarChar(200), password)
            .execute('sp_User_Login');

        const user = result.recordset?.[0];

        if (!user) {
            return res.status(401).json({ success: false, message: 'Email hoặc mật khẩu không đúng' });
        }

        // [QUAN TRỌNG] Mapping đúng tên cột từ SQL (PascalCase)
        // Trong DB: Role, Role_in_store, User_ID, First_Name...
        const systemRole = user.Role ? user.Role.toLowerCase() : 'customer'; 
        const storeRole = user.Role_in_store ? user.Role_in_store.toLowerCase() : null;

        // Logic ưu tiên: Nếu có chức vụ ở cửa hàng (Manager/Staff) thì dùng, nếu không dùng Role hệ thống
        const effectiveRole = storeRole || systemRole;

        // Trả về JSON chuẩn (lowercase keys) cho Frontend
        res.json({
            success: true,
            message: 'Đăng nhập thành công',
            user: {
                id: user.User_ID,
                full_name: `${user.First_Name} ${user.Last_Name || ''}`.trim(),
                email: user.Email,
                role: effectiveRole, // Role chính để check quyền (manager/staff/shipper...)
                store_role: storeRole,
                system_role: systemRole,
                customer_id: user.Customer_ID
            }
        });
    } catch (err) {
        console.error('Login error:', err);
        res.status(500).json({ success: false, message: err.message || 'Lỗi đăng nhập' });
    }
});

// ĐĂNG KÝ
router.post('/register', async (req, res) => {
    const fullName = sanitize(req.body.full_name);
    const email = sanitize(req.body.email).toLowerCase();
    const password = sanitize(req.body.password);
    const phone = sanitize(req.body.phone); // Thêm phone nếu có

    if (!fullName || !email || !password) {
        return res.status(400).json({ success: false, message: 'Vui lòng nhập đầy đủ thông tin' });
    }

    try {
        const pool = await poolPromise;
        const result = await pool.request()
            .input('full_name', sql.NVarChar(150), fullName)
            .input('email', sql.NVarChar(150), email)
            .input('password', sql.NVarChar(200), password)
            .input('phone', sql.NVarChar(20), phone || null)
            .execute('sp_User_Register');

        const user = result.recordset?.[0];
        
        res.json({
            success: true,
            message: 'Đăng ký thành công',
            user: {
                id: user.User_ID,
                full_name: `${user.First_Name} ${user.Last_Name || ''}`.trim(),
                email: user.Email,
                role: user.Role,
                customer_id: user.Customer_ID
            }
        });
    } catch (err) {
        console.error('Register error:', err);
        // Error 51110 là mã lỗi custom trong SP sp_User_Register khi trùng email
        if (err.number === 51110 || err.number === 2627) {
            return res.status(400).json({ success: false, message: 'Email này đã được sử dụng.' });
        }
        res.status(400).json({ success: false, message: err.message || 'Lỗi đăng ký' });
    }
});

module.exports = router;