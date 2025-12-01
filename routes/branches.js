// routes/branches.js
const express = require('express');
const router = express.Router();
const { poolPromise } = require('../db');

router.get('/', async (req, res) => {
    try {
        res.setHeader('Cache-Control', 'no-cache, no-store, must-revalidate');
        res.setHeader('Pragma', 'no-cache');
        res.setHeader('Expires', '0');
        const pool = await poolPromise;
        // [SỬA] Alias cột để khớp với frontend
        const result = await pool.request()
            .query('SELECT Branch_ID AS branch_id, Name AS name, Status AS status FROM dbo.Branch ORDER BY Name');
        
        res.json({ 
            success: true, 
            data: result.recordset 
        });
    } catch (err) {
        console.error('Lỗi khi lấy danh sách chi nhánh:', err);
        res.status(500).json({ 
            success: false, 
            message: err.message || 'Lỗi server' 
        });
    }
});

module.exports = router;