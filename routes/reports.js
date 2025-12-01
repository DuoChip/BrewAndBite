
// // routes/reports.js
// const express = require('express'); // <<< THÊM DÒNG NÀY VÀO ĐẦU FILE
// const router = express.Router();
// const { poolPromise, sql } = require('../db');

// // Lưu ý: sp_ProductSalesByBranch chưa có trong file DB, 
// router.get('/sales', async (req, res) => {
//     try {
//         const { branch_id, start_date, end_date, min_total_sales } = req.query;
//         const pool = await poolPromise;
//         const request = pool.request();
        
//         if (branch_id) request.input('branch_id', sql.Int, parseInt(branch_id));
//         if (start_date) request.input('start_date', sql.DateTime2, new Date(start_date));
//         if (end_date) request.input('end_date', sql.DateTime2, new Date(end_date));
//         if (min_total_sales) request.input('min_total_sales', sql.Decimal(12, 2), parseFloat(min_total_sales));
        
//         const result = await request.execute('sp_ProductSalesByBranch');
//         res.json({ success: true, data: result.recordset });
//     } catch (err) {
//         console.error('Lỗi reports:', err);
//         res.status(500).json({ success: false, message: err.message });
//     }
// });

// // GET: Điểm tích lũy (Gọi Function SQL)
// router.get('/loyalty-points/:customerId', async (req, res) => {
//     try {
//         const customerId = parseInt(req.params.customerId);
//         const { start_date, end_date } = req.query;
        
//         const pool = await poolPromise;
//         const request = pool.request();
        
//         request.input('customer_id', sql.Int, customerId);
//         request.input('start_date', sql.DateTime2, start_date ? new Date(start_date) : null);
//         request.input('end_date', sql.DateTime2, end_date ? new Date(end_date) : null);
        
//         // Gọi Function: dbo.fn_CalculateLoyaltyPoints
//         const result = await request.query(`
//             SELECT dbo.fn_CalculateLoyaltyPoints(@customer_id, @start_date, @end_date) AS total_points
//         `);
        
//         res.json({ 
//             success: true,
//             customer_id: customerId,
//             total_points: result.recordset[0].total_points
//         });
//     } catch (err) {
//         res.status(500).json({ success: false, message: err.message });
//     }
// });

// // GET: Tổng đơn hàng sau giảm giá (Gọi Function SQL)
// router.get('/order-total/:orderId', async (req, res) => {
//     try {
//         const orderId = parseInt(req.params.orderId);
//         const pool = await poolPromise;
//         const request = pool.request();
        
//         request.input('order_id', sql.Int, orderId);
        
//         // Gọi Function: dbo.fn_CalculateOrderTotalWithDiscount
//         const result = await request.query(`
//             SELECT dbo.fn_CalculateOrderTotalWithDiscount(@order_id) AS final_total
//         `);
        
//         res.json({ 
//             success: true,
//             order_id: orderId,
//             final_total: result.recordset[0].final_total
//         });
//     } catch (err) {
//         res.status(500).json({ success: false, message: err.message });
//     }
// });

// module.exports = router;


// START OF FILE routes/reports.js

const express = require('express');
const router = express.Router();
const { sql, poolPromise } = require('../db');

// API: Lấy tổng hợp báo cáo (Summary + Charts + Top Products)
router.get('/summary', async (req, res) => {
    try {
        const pool = await poolPromise;
        const { start, end, branch_id } = req.query;

        // 1. Base Filter Conditions
        // Lưu ý: Status = 'completed' mới tính doanh thu
        let whereClause = "WHERE o.Status = 'completed'";
        
        if (start) whereClause += ` AND CAST(o.Order_time AS DATE) >= '${start}'`;
        if (end) whereClause += ` AND CAST(o.Order_time AS DATE) <= '${end}'`;
        
        // Filter chi nhánh: Cần join Order_Detail để biết chi nhánh nào
        // Tuy nhiên, bảng Orders không có Branch_ID, mà Order_Detail mới có.
        // Giả sử đơn hàng có thể gồm nhiều món từ nhiều chi nhánh (theo thiết kế DB của bạn), 
        // nhưng thường 1 Order thuộc về 1 ngữ cảnh đặt hàng. 
        // Ở đây ta filter dựa trên sự tồn tại của item thuộc branch đó trong order.
        
        let branchJoin = "";
        if (branch_id) {
            // Chỉ lấy những Order có chứa sản phẩm từ Branch_ID này
            whereClause += ` AND EXISTS (SELECT 1 FROM Order_Detail od WHERE od.Order_ID = o.Order_ID AND od.Branch_ID = ${branch_id})`;
        }

        // --- QUERY 1: TỔNG QUAN (Card Header) ---
        const qSummary = `
            SELECT 
                SUM(o.Total_base_price) AS Revenue,
                COUNT(DISTINCT o.Order_ID) AS TotalOrders,
                (SELECT SUM(Quantity) FROM Order_Detail od WHERE od.Order_ID IN (SELECT Order_ID FROM Orders o ${whereClause})) AS TotalProducts
            FROM Orders o
            ${whereClause}
        `;

        // --- QUERY 2: BIỂU ĐỒ DOANH THU THEO NGÀY ---
        const qChart = `
            SELECT 
                CAST(o.Order_time AS DATE) AS ReportDate,
                SUM(o.Total_base_price) AS DailyRevenue
            FROM Orders o
            ${whereClause}
            GROUP BY CAST(o.Order_time AS DATE)
            ORDER BY ReportDate ASC
        `;

        // --- QUERY 3: TOP SẢN PHẨM ---
        // Join Product -> Order_Detail -> Orders
        const qTopProducts = `
            SELECT TOP 5
                p.Name AS ProductName,
                SUM(od.Quantity) AS TotalQty,
                SUM(od.Unit_price * od.Quantity) AS ProductRevenue
            FROM Order_Detail od
            JOIN Product p ON od.Product_ID = p.Product_ID
            JOIN Orders o ON od.Order_ID = o.Order_ID
            ${whereClause} -- Filter điều kiện trên Orders
            ${branch_id ? `AND od.Branch_ID = ${branch_id}` : ''} -- Filter chính xác item thuộc chi nhánh
            GROUP BY p.Product_ID, p.Name
            ORDER BY ProductRevenue DESC
        `;

        // --- QUERY 4: DANH MỤC (Category) ---
        // Category -> Belong_to -> Product -> Order_Detail
        const qCategory = `
            SELECT 
                c.Name AS CategoryName,
                SUM(od.Unit_price * od.Quantity) AS CatRevenue
            FROM Category c
            JOIN Belong_to bt ON c.Category_ID = bt.Category_ID
            JOIN Product p ON bt.Product_ID = p.Product_ID
            JOIN Order_Detail od ON p.Product_ID = od.Product_ID
            JOIN Orders o ON od.Order_ID = o.Order_ID
            ${whereClause}
            ${branch_id ? `AND od.Branch_ID = ${branch_id}` : ''}
            GROUP BY c.Category_ID, c.Name
        `;

        // Execute Queries Parallelly (hoặc tuần tự)
        const resultSummary = await pool.request().query(qSummary);
        const resultChart = await pool.request().query(qChart);
        const resultTop = await pool.request().query(qTopProducts);
        const resultCat = await pool.request().query(qCategory);

        res.json({
            success: true,
            summary: {
                revenue: resultSummary.recordset[0]?.Revenue || 0,
                orders: resultSummary.recordset[0]?.TotalOrders || 0,
                products: resultSummary.recordset[0]?.TotalProducts || 0
            },
            chartData: resultChart.recordset.map(r => ({
                date: r.ReportDate,
                revenue: r.DailyRevenue
            })),
            topProducts: resultTop.recordset.map(r => ({
                name: r.ProductName,
                quantity: r.TotalQty,
                revenue: r.ProductRevenue
            })),
            categoryData: resultCat.recordset.map(r => ({
                category: r.CategoryName,
                revenue: r.CatRevenue
            }))
        });

    } catch (err) {
        console.error('Report Error:', err);
        res.status(500).json({ success: false, message: err.message });
    }
});

module.exports = router;