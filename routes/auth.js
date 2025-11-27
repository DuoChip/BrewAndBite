const express = require('express');
const router = express.Router();
const { poolPromise, sql } = require('../db');

const sanitize = (value = '') => (typeof value === 'string' ? value.trim() : '');

// ĐĂNG NHẬP
router.post('/login', async (req, res) => {
    const email = sanitize(req.body.email).toLowerCase();
    const password = sanitize(req.body.password);

    if (!email || !password) {
        return res.status(400).json({ success: false, message: 'Vui lòng nhập email và mật khẩu' });
    }

    try {
        const pool = await poolPromise;
        // Gọi SP mới đã sửa
        const result = await pool.request()
            .input('email', sql.NVarChar(150), email)
            .input('password', sql.NVarChar(200), password)
            .execute('sp_User_Login');

        const user = result.recordset?.[0];

        if (!user) {
            return res.status(401).json({ success: false, message: 'Email hoặc mật khẩu không đúng' });
        }

        const systemRole = user.role; 
        const storeRole = user.role_in_store;

        const effectiveRole = storeRole || systemRole;

        // Trả về Role cho Client
        res.json({
            success: true,
            message: 'Đăng nhập thành công',
            user: {
                id: user.user_id,
                full_name: `${user.first_name} ${user.last_name || ''}`.trim(),
                email: user.email,
                role: effectiveRole, // <--- QUAN TRỌNG: Gửi role về
                store_role: storeRole,
                system_role: systemRole,
                customer_id: user.customer_id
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

    if (!fullName || !email || !password) {
        return res.status(400).json({ success: false, message: 'Vui lòng nhập đầy đủ thông tin' });
    }

    try {
        const pool = await poolPromise;
        const result = await pool.request()
            .input('full_name', sql.NVarChar(150), fullName)
            .input('email', sql.NVarChar(150), email)
            .input('password', sql.NVarChar(200), password)
            .execute('sp_User_Register');

        const user = result.recordset?.[0];
        
        res.json({
            success: true,
            message: 'Đăng ký thành công',
            user: {
                id: user.user_id,
                full_name: `${user.first_name} ${user.last_name || ''}`.trim(),
                email: user.email,
                role: user.role,
                customer_id: user.customer_id
            }
        });
    } catch (err) {
        console.error('Register error:', err);
        // Xử lý lỗi trùng email từ SQL (Error 51001)
        if (err.number === 51001) {
            return res.status(400).json({ success: false, message: 'Email này đã được sử dụng.' });
        }
        res.status(400).json({ success: false, message: err });
    }
});

module.exports = router;