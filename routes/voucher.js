const express = require('express');
const router = express.Router();
const { poolPromise, sql } = require('../db');

// GET List
router.get('/list', async (req, res) => {
    try {
        const pool = await poolPromise;
        // Query tương thích: Lấy cột Name đặt alias là voucher_code cho frontend dùng
        const result = await pool.request()
            .query(`
                SELECT 
                    Voucher_ID AS voucher_id,
                    Name AS voucher_code,
                    Discount_rate AS discount_rate,
                    Condition_text AS condition_text,
                    Validity_start AS validity_start,
                    Validity_end AS validity_end,
                    CASE 
                        WHEN Validity_start IS NOT NULL AND Validity_end IS NOT NULL THEN
                            CASE 
                                WHEN CAST(GETDATE() AS DATE) < Validity_start THEN 'Chưa có hiệu lực'
                                WHEN CAST(GETDATE() AS DATE) > Validity_end THEN 'Đã hết hạn'
                                ELSE 'Còn hiệu lực'
                            END
                        ELSE 'Còn hiệu lực'
                    END AS status
                FROM dbo.Voucher
                ORDER BY Voucher_ID DESC
            `);

        res.json({ success: true, data: result.recordset });
    } catch (err) {
        console.error('Get voucher list error:', err);
        res.status(500).json({ success: false, message: err.message });
    }
});

// POST Apply
router.post('/apply', async (req, res) => {
    try {
        const { order_id, voucher_code } = req.body;
        if (!order_id || !voucher_code) {
            return res.status(400).json({ success: false, message: 'Thiếu thông tin' });
        }

        const pool = await poolPromise;
        const trimmedCode = voucher_code.trim().toUpperCase();
        
        const result = await pool.request()
            .input('order_id', sql.Int, parseInt(order_id))
            .input('voucher_code', sql.NVarChar(50), trimmedCode)
            .execute('sp_ApplyVoucher');

        const info = result.recordset[0] || {};
        
        res.json({
            success: true,
            message: info.message || 'Áp dụng thành công',
            voucher: {
                voucher_id: info.voucher_id,
                voucher_code: info.voucher_code,
                discount_rate: info.discount_rate
            }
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