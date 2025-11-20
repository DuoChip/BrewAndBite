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
        const result = await pool.request()
            .input('email', sql.NVarChar(150), email)
            .input('password', sql.NVarChar(200), password)
            .execute('sp_User_Login');

        const user = result.recordset?.[0];
        if (!user) {
            return res.status(401).json({ success: false, message: 'Email hoặc mật khẩu không đúng' });
        }

        res.json({
            success: true,
            message: 'Đăng nhập thành công',
            user: {
                id: user.user_id,
                full_name: user.full_name,
                email: user.email,
                avatar: user.avatar_url,
                customer_id: user.customer_id
            }
        });
    } catch (err) {
        console.error('Auth login error:', err);
        res.status(500).json({ success: false, message: err.message || 'Lỗi đăng nhập' });
    }
});

router.post('/register', async (req, res) => {
    const fullName = sanitize(req.body.full_name);
    const email = sanitize(req.body.email).toLowerCase();
    const password = sanitize(req.body.password);
    const customerId = req.body.customer_id ? parseInt(req.body.customer_id, 10) : null;

    if (!fullName || !email || !password) {
        return res.status(400).json({ success: false, message: 'Vui lòng nhập đầy đủ họ tên, email và mật khẩu' });
    }

    try {
        const pool = await poolPromise;
        const result = await pool.request()
            .input('full_name', sql.NVarChar(150), fullName)
            .input('email', sql.NVarChar(150), email)
            .input('password', sql.NVarChar(200), password)
            .input('customer_id', sql.Int, customerId || null)
            .execute('sp_User_Register');

        const user = result.recordset?.[0];
        res.json({
            success: true,
            message: 'Đăng ký thành công',
            user: {
                id: user.user_id,
                full_name: user.full_name,
                email: user.email,
                avatar: user.avatar_url,
                customer_id: user.customer_id
            }
        });
    } catch (err) {
        console.error('Auth register error:', err);
        res.status(400).json({ success: false, message: err.message || 'Không thể đăng ký' });
    }
});

module.exports = router;

