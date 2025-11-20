// =============================================
// File: routes/reports.js
// Mô tả: API routes cho Reports - gọi stored procedures và functions
// =============================================

const express = require('express');
const router = express.Router();
const { poolPromise, sql } = require('../db');

// =============================================
// GET: Báo cáo doanh thu (gọi sp_ProductSalesByBranch)
// =============================================
router.get('/sales', async (req, res) => {
    try {
        const { branch_id, start_date, end_date, min_total_sales } = req.query;
        
        const pool = await poolPromise;
        const request = pool.request();
        
        if (branch_id) {
            request.input('branch_id', sql.Int, parseInt(branch_id));
        }
        if (start_date) {
            request.input('start_date', sql.DateTime2, new Date(start_date));
        }
        if (end_date) {
            request.input('end_date', sql.DateTime2, new Date(end_date));
        }
        if (min_total_sales) {
            request.input('min_total_sales', sql.Decimal(12, 2), parseFloat(min_total_sales));
        }
        
        const result = await request.execute('sp_ProductSalesByBranch');
        
        res.json({ 
            success: true, 
            data: result.recordset 
        });
    } catch (err) {
        console.error('Lỗi khi lấy báo cáo:', err);
        res.status(500).json({ 
            success: false, 
            message: err.message || 'Lỗi server' 
        });
    }
});

// =============================================
// GET: Tính điểm tích lũy (gọi fn_CalculateLoyaltyPoints)
// =============================================
router.get('/loyalty-points/:customerId', async (req, res) => {
    try {
        const customerId = parseInt(req.params.customerId);
        const { start_date, end_date } = req.query;
        
        const pool = await poolPromise;
        const request = pool.request();
        
        request.input('customer_id', sql.Int, customerId);
        if (start_date) {
            request.input('start_date', sql.DateTime2, new Date(start_date));
        }
        if (end_date) {
            request.input('end_date', sql.DateTime2, new Date(end_date));
        }
        
        const result = await request.query(`
            SELECT dbo.fn_CalculateLoyaltyPoints(
                @customer_id, 
                @start_date, 
                @end_date
            ) AS total_points
        `);
        
        res.json({ 
            success: true,
            customer_id: customerId,
            total_points: result.recordset[0].total_points
        });
    } catch (err) {
        console.error('Lỗi khi tính điểm tích lũy:', err);
        res.status(500).json({ 
            success: false, 
            message: err.message || 'Lỗi server' 
        });
    }
});

// =============================================
// GET: Tính tổng đơn hàng với giảm giá (gọi fn_CalculateOrderTotalWithDiscount)
// =============================================
router.get('/order-total/:orderId', async (req, res) => {
    try {
        const orderId = parseInt(req.params.orderId);
        
        const pool = await poolPromise;
        const request = pool.request();
        
        request.input('order_id', sql.Int, orderId);
        
        const result = await request.query(`
            SELECT dbo.fn_CalculateOrderTotalWithDiscount(@order_id) AS final_total
        `);
        
        res.json({ 
            success: true,
            order_id: orderId,
            final_total: result.recordset[0].final_total
        });
    } catch (err) {
        console.error('Lỗi khi tính tổng đơn hàng:', err);
        res.status(500).json({ 
            success: false, 
            message: err.message || 'Lỗi server' 
        });
    }
});

module.exports = router;

