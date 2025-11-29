const express = require('express');
const router = express.Router();
const { poolPromise, sql } = require('../db');

// GET List
router.get('/list', async (req, res) => {
    try {
        const pool = await poolPromise;
        // Query alias chuẩn cho frontend
        const result = await pool.request().query(`
            SELECT 
                Voucher_ID AS voucher_id,
                Name AS voucher_code,
                Discount_rate AS discount_rate,
                Condition AS condition_text,
                Validity_Start_date AS validity_start,
                Validity_End_date AS validity_end,
                CASE 
                    WHEN GETDATE() < Validity_Start_date THEN 'Chưa có hiệu lực'
                    WHEN GETDATE() > Validity_End_date THEN 'Đã hết hạn'
                    ELSE 'Còn hiệu lực'
                END AS status
            FROM dbo.Voucher
            ORDER BY Voucher_ID DESC
        `);
        res.json({ success: true, data: result.recordset });
    } catch (err) {
        res.status(500).json({ success: false, message: err.message });
    }
});

// POST Apply
router.post('/apply', async (req, res) => {
    try {
        const { order_id, voucher_code } = req.body;
        const pool = await poolPromise;
        
        const result = await pool.request()
            .input('order_id', sql.Int, parseInt(order_id))
            .input('voucher_code', sql.NVarChar(50), voucher_code)
            .execute('sp_ApplyVoucher');

        // SP trả về message, voucher_id, applied_amount...
        res.json({
            success: true,
            message: result.recordset[0]?.message || 'Áp dụng thành công',
            voucher: result.recordset[0]
        });
    } catch (err) {
        res.status(400).json({ success: false, message: err.message });
    }
});


// DELETE Remove
router.delete('/remove/:orderId', async (req, res) => {
    try {
        const orderId = parseInt(req.params.orderId);
        const pool = await poolPromise;
        await pool.request()
            .input('order_id', sql.Int, orderId)
            .execute('sp_RemoveVoucher');

        res.json({ success: true, message: 'Đã xóa voucher' });
    } catch (err) {
        res.status(400).json({ success: false, message: err.message });
    }
});

// GET Info
router.get('/info/:code', async (req, res) => {
    try {
        const voucherCode = req.params.code.trim();
        const pool = await poolPromise;
        const result = await pool.request()
            .input('voucher_code', sql.NVarChar(50), voucherCode)
            .execute('sp_GetVoucherInfo');

        if (result.recordset.length === 0) {
            return res.status(404).json({ success: false, message: 'Không tìm thấy voucher' });
        }
        res.json({ success: true, data: result.recordset[0] });
    } catch (err) {
        res.status(400).json({ success: false, message: err.message });
    }
});

module.exports = router;