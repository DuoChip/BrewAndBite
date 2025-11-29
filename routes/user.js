const express = require('express');
const router = express.Router();
const { poolPromise, sql } = require('../db');

// GET Profile (Lấy thông tin + SĐT)
router.get('/profile/:id', async (req, res) => {
    try {
        const pool = await poolPromise;
        const result = await pool.request()
            .input('uid', sql.Int, req.params.id)
            .query(`
                SELECT u.First_Name, u.Last_Name, u.Email, p.Phone_no_User 
                FROM dbo.[User] u
                LEFT JOIN dbo.Phone_number p ON u.User_ID = p.User_ID
                WHERE u.User_ID = @uid
            `);
        res.json({ success: true, data: result.recordset[0] });
    } catch (err) { res.status(500).json({ success: false, message: err.message }); }
});

// POST Update Profile
router.post('/profile', async (req, res) => {
    const { user_id, first_name, last_name, phone } = req.body;
    try {
        const pool = await poolPromise;
        await pool.request()
            .input('user_id', sql.Int, user_id)
            .input('first_name', sql.NVarChar(80), first_name)
            .input('last_name', sql.NVarChar(80), last_name)
            .input('phone', sql.NVarChar(20), phone)
            .execute('sp_Update_UserProfile');
        res.json({ success: true, message: 'Cập nhật thành công' });
    } catch (err) { res.status(500).json({ success: false, message: err.message }); }
});

// GET Addresses
router.get('/addresses/:id', async (req, res) => {
    try {
        const pool = await poolPromise;
        const result = await pool.request()
            .input('user_id', sql.Int, req.params.id)
            .execute('sp_Get_UserAddresses');
        res.json({ success: true, data: result.recordset });
    } catch (err) { res.status(500).json({ success: false, message: err.message }); }
});

// POST Add Address
router.post('/address', async (req, res) => {
    const { user_id, house, street, region_id } = req.body;
    try {
        const pool = await poolPromise;
        await pool.request()
            .input('user_id', sql.Int, user_id)
            .input('house_number', sql.NVarChar(50), house)
            .input('street_name', sql.NVarChar(150), street)
            .input('region_id', sql.Int, region_id)
            .execute('sp_Add_UserAddress');
        res.json({ success: true, message: 'Thêm địa chỉ thành công' });
    } catch (err) { res.status(500).json({ success: false, message: err.message }); }
});

// GET Regions (Để đổ vào dropdown chọn quận)
router.get('/regions', async (req, res) => {
    try {
        const pool = await poolPromise;
        const result = await pool.request().query('SELECT * FROM Region');
        res.json({ success: true, data: result.recordset });
    } catch (err) { res.status(500).json({ success: false, message: err.message }); }
});

module.exports = router;