// =============================================
// File: routes/branches.js
// Mô tả: API routes cho Branches
// =============================================

const express = require('express');
const router = express.Router();
const { poolPromise } = require('../db');

// =============================================
// GET: Lấy danh sách chi nhánh
// =============================================
router.get('/', async (req, res) => {
    try {
        const pool = await poolPromise;
        const result = await pool.request()
            .query('SELECT branch_id, name, status FROM dbo.Branch ORDER BY name');
        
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

