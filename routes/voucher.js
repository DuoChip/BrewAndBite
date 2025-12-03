
// routes/voucher.js
const express = require('express'); // <<< THÊM DÒNG NÀY VÀO ĐẦU FILE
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
                WHERE Name <> 'VIP_LOYALTY_10' 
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


// Kiểm tra đủ điều kiện nhận thưởng VIP discount thêm 10%, Được nhớ gọi hàm này để check và tự động apply thêm voucher VIP_LOYALTY nếu đủ điều kiện
// router.post('/check-loyalty', async (req, res) => {
//     try {
//         const { customer_id, month, year } = req.body;

//         const now = new Date();
//         const checkMonth = month || (now.getMonth() + 1); // JS getMonth() trả về 0-11 nên phải +1
//         const checkYear = year || now.getFullYear();

//         if (!customer_id) {
//             return res.status(400).json({ success: false, message: 'Thiếu customer_id' });
//         }

//         const pool = await poolPromise;
        
//         const result = await pool.request()
//             .input('customer_id', sql.Int, parseInt(customer_id))
//             .input('month', sql.Int, parseInt(checkMonth))
//             .input('year', sql.Int, parseInt(checkYear))
//             .input('spending_threshold', sql.Decimal(18, 2), 1000000) // override mức tiền chỉ tiêu, mặc định 1 triệu
//             .execute('dbo.sp_CheckLoyaltyEligibility');

//         // Nếu SP trả về dòng dữ liệu -> Đủ điều kiện
//         if (result.recordset.length > 0) {
//             res.json({
//                 success: true,
//                 eligible: true, 
//                 data: result.recordset[0] 
//             });
//         } else {
//             // Nếu SP không trả về gì -> Chưa đủ điều kiện
//             res.json({
//                 success: true,
//                 eligible: false,
//                 message: 'Chưa đạt mức chi tiêu yêu cầu trong tháng này.'
//             });
//         }

//     } catch (err) {
//         console.error('Lỗi check-loyalty:', err);
//         res.status(500).json({ success: false, message: err.message });
//     }
// });


// API Check Loyalty (Đã được rút gọn nhờ Helper)
router.post('/check-loyalty', async (req, res) => {
    try {
        const { customer_id } = req.body;
        
        // Gọi hàm dùng chung
        const isEligible = await checkVipStatus(customer_id);

        if (isEligible) {
            res.json({ success: true, eligible: true, message: 'Đủ điều kiện VIP' });
        } else {
            res.json({ success: true, eligible: false, message: 'Chưa đủ điều kiện' });
        }
    } catch (err) {
        res.status(500).json({ success: false, message: err.message });
    }
});

router.post('/progress', async (req, res) => {
    try {
        const { customer_id } = req.body;
        if (!customer_id) return res.json({ success: false, spending: 0 });

        const now = new Date();
        const pool = await poolPromise;
        const currentMonth = now.getMonth() + 1; 
        
        const result = await pool.request()
            .input('customer_id', sql.Int, parseInt(customer_id))
            .input('month', sql.Int, currentMonth)
            .input('year', sql.Int, now.getFullYear())
            .execute('dbo.sp_GetLoyaltyProgress');

        const spending = result.recordset[0]?.Current_Spending || 0;
        
        // Ngưỡng thưởng 
        const threshold = 1000000; 

        res.json({
            success: true,
            spending: spending,
            threshold: threshold,
            percent: Math.min((spending / threshold) * 100, 100),
            remaining: Math.max(threshold - spending, 0),
            isEligible: spending >= threshold
        });
    } catch (err) {
        console.error(err);
        res.status(500).json({ success: false, message: err.message });
    }
});

module.exports = router;