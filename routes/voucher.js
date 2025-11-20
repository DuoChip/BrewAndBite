// =============================================
// File: routes/voucher.js
// Mô tả: API routes cho Voucher - áp dụng/xóa mã giảm giá
// =============================================

const express = require('express');
const router = express.Router();
const { poolPromise, sql } = require('../db');

// GET /api/voucher/list - Lấy danh sách tất cả voucher
router.get('/list', async (req, res) => {
    try {
        const pool = await poolPromise;
        const result = await pool.request()
            .query(`
                SELECT 
                    voucher_id,
                    name AS voucher_code,
                    discount_rate,
                    condition_text,
                    validity_start,
                    validity_end,
                    CASE 
                        WHEN validity_start IS NOT NULL AND validity_end IS NOT NULL THEN
                            CASE 
                                WHEN CAST(GETDATE() AS DATE) < validity_start THEN 'Chưa có hiệu lực'
                                WHEN CAST(GETDATE() AS DATE) > validity_end THEN 'Đã hết hạn'
                                ELSE 'Còn hiệu lực'
                            END
                        ELSE 'Còn hiệu lực'
                    END AS status
                FROM dbo.Voucher
                ORDER BY voucher_id DESC
            `);

        res.json({
            success: true,
            data: result.recordset
        });
    } catch (err) {
        console.error('Get voucher list error:', err);
        res.status(500).json({ 
            success: false, 
            message: err.message || 'Lỗi khi lấy danh sách voucher' 
        });
    }
});

// POST /api/voucher/apply - Áp dụng voucher cho đơn hàng
router.post('/apply', async (req, res) => {
    try {
        const { order_id, voucher_code } = req.body;
        
        if (!order_id || !voucher_code) {
            return res.status(400).json({ 
                success: false, 
                message: 'Thiếu thông tin: order_id và voucher_code là bắt buộc' 
            });
        }

        const pool = await poolPromise;
        const trimmedCode = voucher_code.trim().toUpperCase();
        console.log('Applying voucher:', { order_id, voucher_code: trimmedCode });
        
        const result = await pool.request()
            .input('order_id', sql.Int, parseInt(order_id))
            .input('voucher_code', sql.NVarChar(50), trimmedCode)
            .execute('sp_ApplyVoucher');

        const voucherInfo = result.recordset[0] || {};
        
        res.json({
            success: true,
            message: voucherInfo.message || 'Áp dụng voucher thành công',
            voucher: {
                voucher_id: voucherInfo.voucher_id,
                voucher_code: voucherInfo.voucher_code,
                discount_rate: voucherInfo.discount_rate
            }
        });
    } catch (err) {
        console.error('Apply voucher error:', err);
        res.status(400).json({ 
            success: false, 
            message: err.message || 'Lỗi khi áp dụng voucher' 
        });
    }
});

// DELETE /api/voucher/remove/:orderId - Xóa voucher khỏi đơn hàng
router.delete('/remove/:orderId', async (req, res) => {
    try {
        const orderId = parseInt(req.params.orderId);
        
        if (!orderId || orderId <= 0) {
            return res.status(400).json({ 
                success: false, 
                message: 'order_id không hợp lệ' 
            });
        }

        const pool = await poolPromise;
        const result = await pool.request()
            .input('order_id', sql.Int, orderId)
            .execute('sp_RemoveVoucher');

        res.json({
            success: true,
            message: 'Đã xóa voucher khỏi đơn hàng'
        });
    } catch (err) {
        console.error('Remove voucher error:', err);
        res.status(400).json({ 
            success: false, 
            message: err.message || 'Lỗi khi xóa voucher' 
        });
    }
});

// GET /api/voucher/info/:code - Lấy thông tin voucher
router.get('/info/:code', async (req, res) => {
    try {
        const voucherCode = req.params.code.trim();
        
        if (!voucherCode) {
            return res.status(400).json({ 
                success: false, 
                message: 'Mã voucher không được để trống' 
            });
        }

        const pool = await poolPromise;
        const result = await pool.request()
            .input('voucher_code', sql.NVarChar(50), voucherCode)
            .execute('sp_GetVoucherInfo');

        if (result.recordset.length === 0) {
            return res.status(404).json({ 
                success: false, 
                message: 'Không tìm thấy voucher' 
            });
        }

        res.json({
            success: true,
            data: result.recordset[0]
        });
    } catch (err) {
        console.error('Get voucher info error:', err);
        res.status(400).json({ 
            success: false, 
            message: err.message || 'Lỗi khi lấy thông tin voucher' 
        });
    }
});

module.exports = router;

