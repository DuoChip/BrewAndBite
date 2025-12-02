// routes/cart.js
const express = require('express'); // <<< THÊM DÒNG NÀY VÀO ĐẦU FILE
const router = express.Router();
const { poolPromise, sql } = require('../db');
const { checkVipStatus } = require('../utils/loyaltyHelper'); 


const parseItemKey = (key = '') => {
    if (!key) return null;
    const parts = key.split('-');
    if (parts.length !== 3) return null;

    const [orderId, productId, branchId] = parts.map((part) => parseInt(part, 10));
    if ([orderId, productId, branchId].some(num => Number.isNaN(num) || num <= 0)) {
        return null;
    }
    return { orderId, productId, branchId };
};

// GET /api/cart?customer_id=1
router.get('/', async (req, res) => {
    const userIdInput = parseInt(req.query.customer_id || '0', 10);
    if (!userIdInput) return res.status(400).json({ success: false, message: 'Missing ID' });

    try {
        const pool = await poolPromise;
        
        // 1. Lấy danh sách món
        const cartResult = await pool.request()
            .input('customer_id', sql.Int, userIdInput)
            .execute('sp_Cart_GetItems');

        const items = cartResult.recordset || [];
        const cartId = items[0]?.order_id || null;
        
        const subtotal = items.reduce((acc, item) => acc + Number(item.line_total || 0), 0);

        let dbFinalTotal = subtotal; 
        let voucherInfo = null;
        let isVip = false;

        if (cartId) {
            // 2. Query lấy thông tin Order & Voucher từ DB
            const orderInfoRes = await pool.request()
                .input('oid', sql.Int, cartId)
                .query(`
                    SELECT Total_Amount FROM dbo.[Order] WHERE Order_ID = @oid;
                    SELECT v.Name, v.Discount_rate FROM dbo.[Use] u JOIN dbo.Voucher v ON u.Voucher_ID = v.Voucher_ID WHERE u.Order_ID = @oid;
                `);
            
            if (orderInfoRes.recordsets[0].length > 0) dbFinalTotal = orderInfoRes.recordsets[0][0].Total_Amount;
            if (orderInfoRes.recordsets[1].length > 0) {
                voucherInfo = { voucher_code: orderInfoRes.recordsets[1][0].Name, discount_rate: orderInfoRes.recordsets[1][0].Discount_rate };
            }

            // 3. TẬN DỤNG HÀM HELPER (TÁI SỬ DỤNG LOGIC)
            // Không cần viết lại câu lệnh execute SP dài dòng
            isVip = await checkVipStatus(userIdInput);
        }

        const finalDisplayTotal = (cartId && dbFinalTotal !== undefined) ? dbFinalTotal : subtotal;

        res.json({
            success: true,
            customerId: userIdInput,
            cartId,
            isVip, // <--- Kết quả từ Helper
            summary: {
                totalItems: items.reduce((acc, item) => acc + item.quantity, 0),
                subtotal: subtotal,
                total: finalDisplayTotal
            },
            items,
            voucher: voucherInfo
        });

    } catch (err) {
        console.error('Cart GET error:', err);
        res.status(500).json({ success: false, message: err.message });
    }
});



// POST /api/cart/items
router.post('/items', async (req, res) => {
    const { customer_id, product_id, quantity, branch_id } = req.body;
    if (!customer_id || !product_id || !quantity) {
        return res.status(400).json({ success: false, message: 'Thiếu thông tin' });
    }

    try {
        const pool = await poolPromise;
        await pool.request()
            .input('customer_id', sql.Int, customer_id)
            .input('product_id', sql.Int, product_id)
            .input('quantity', sql.Int, quantity)
            .input('branch_id', sql.Int, branch_id || 1)
            .execute('sp_Cart_AddItem');

        res.json({ success: true, message: 'Đã thêm vào giỏ hàng' });
    } catch (err) {
        console.error('Cart ADD error:', err);
        res.status(400).json({ success: false, message: err.message });
    }
});

// PUT /api/cart/items/:itemKey
// router.put('/items/:itemKey', async (req, res) => {
//     const identifiers = parseItemKey(req.params.itemKey);
//     const { quantity } = req.body;

//     if (!identifiers || quantity === undefined) {
//         return res.status(400).json({ success: false, message: 'Thiếu dữ liệu cập nhật' });
//     }

//     try {
//         const pool = await poolPromise;
//         await pool.request()
//             .input('order_id', sql.Int, identifiers.orderId)
//             .input('product_id', sql.Int, identifiers.productId)
//             .input('branch_id', sql.Int, identifiers.branchId)
//             .input('quantity', sql.Int, quantity)
//             .execute('sp_Cart_UpdateItem');

//         res.json({ success: true, message: 'Đã cập nhật giỏ hàng' });
//     } catch (err) {
//         console.error('Cart update error:', err);
//         res.status(400).json({ success: false, message: err.message || 'Lỗi cập nhật giỏ hàng' });
//     }
// });

router.put('/items/:key', async (req, res) => {
    const { key } = req.params; 
    const { quantity } = req.body;
    // Tách key: orderId-productId-branchId
    const parts = key.split('-');
    const order_id = parseInt(parts[0]);
    const product_id = parseInt(parts[1]);
    const branch_id = parseInt(parts[2]) || 0;

    try {
        const pool = await poolPromise;
        await pool.request()
            .input('order_id', sql.Int, order_id)
            .input('product_id', sql.Int, product_id)
            .input('branch_id', sql.Int, branch_id)
            .input('quantity', sql.Int, quantity)
            .execute('sp_Cart_UpdateItem');
        res.json({ success: true });
    } catch(err) { res.status(400).json({ success: false, message: err.message }); }
});


// DELETE /api/cart/items/:itemKey
router.delete('/items/:itemKey', async (req, res) => {
    const identifiers = parseItemKey(req.params.itemKey);
    if (!identifiers) {
        return res.status(400).json({ success: false, message: 'Mã giỏ hàng không hợp lệ' });
    }

    try {
        const pool = await poolPromise;
        await pool.request()
            .input('order_id', sql.Int, identifiers.orderId)
            .input('product_id', sql.Int, identifiers.productId)
            .input('branch_id', sql.Int, identifiers.branchId)
            .execute('sp_Cart_RemoveItem');

        res.json({ success: true, message: 'Đã xóa khỏi giỏ' });
    } catch (err) {
        console.error('Cart remove error:', err);
        res.status(400).json({ success: false, message: err.message || 'Lỗi xóa sản phẩm khỏi giỏ' });
    }
});

// router.delete('/clear', async (req, res) => {
//     const customerId = parseInt(req.query.customer_id);
//     if (!customerId) return res.status(400).json({ success: false, message: 'Missing customer_id' });

//     try {
//         const pool = await poolPromise;
//         // Tìm Order ID đang ở trạng thái 'đã đặt'
//         const findOrder = await pool.request()
//             .input('uid', sql.Int, customerId)
//             .query(`SELECT TOP 1 Order_ID FROM dbo.[Order] 
//                     WHERE Place_Customer_ID = @uid AND (Status = N'đã đặt' OR Status = 'placed')`);
        
//         if (findOrder.recordset.length > 0) {
//             const orderId = findOrder.recordset[0].Order_ID;
            
//             // Thực hiện xóa (Transaction để đảm bảo sạch sẽ)
//             const transaction = new sql.Transaction(pool);
//             await transaction.begin();
//             try {
//                 const request = new sql.Request(transaction);
//                 request.input('oid', sql.Int, orderId);
                
//                 // 1. Xóa chi tiết món ăn
//                 await request.query("DELETE FROM dbo.Include WHERE Order_ID = @oid");
//                 // 2. Xóa voucher đã áp dụng (nếu có)
//                 await request.query("DELETE FROM dbo.[Use] WHERE Order_ID = @oid");
//                 // 3. Xóa luôn đơn hàng (để lần sau thêm món sẽ tạo đơn mới với Branch mới)
//                 await request.query("DELETE FROM dbo.[Order] WHERE Order_ID = @oid");
                
//                 await transaction.commit();
//             } catch (err) {
//                 await transaction.rollback();
//                 throw err;
//             }
//         }
//         res.json({ success: true, message: 'Đã dọn sạch giỏ hàng' });
//     } catch (err) {
//         console.error('Clear cart error:', err);
//         res.status(500).json({ success: false, message: err.message });
//     }
// });

router.delete('/clear', async (req, res) => {
    const customerId = parseInt(req.query.customer_id);
    if (!customerId) return res.status(400).json({ success: false, message: 'Missing customer_id' });

    try {
        const pool = await poolPromise;
        const transaction = new sql.Transaction(pool);
        await transaction.begin();
        
        try {
            const request = new sql.Request(transaction);
            request.input('uid', sql.Int, customerId);

            // Chỉ xóa đơn có status = N'trong giỏ'
            const deleteCondition = "WHERE Order_ID IN (SELECT Order_ID FROM dbo.[Order] WHERE Place_Customer_ID = @uid AND Status = N'trong giỏ')";

            await request.query(`DELETE FROM dbo.Include ${deleteCondition}`);
            await request.query(`DELETE FROM dbo.[Use] ${deleteCondition}`);
            await request.query(`DELETE FROM dbo.[Order] WHERE Place_Customer_ID = @uid AND Status = N'trong giỏ'`);
            
            await transaction.commit();
            res.json({ success: true, message: 'Đã dọn sạch giỏ hàng' });
        } catch (err) {
            await transaction.rollback();
            throw err;
        }
    } catch (err) {
        res.status(500).json({ success: false, message: err.message });
    }
});

router.post('/checkout', async (req, res) => {
    const { order_id } = req.body;
    if (!order_id) return res.status(400).json({ success: false, message: 'Missing order_id' });

    try {
        const pool = await poolPromise;
        await pool.request()
            .input('order_id', sql.Int, order_id)
            .execute('sp_Checkout_Order');
            
        res.json({ success: true, message: 'Đặt hàng thành công!' });
    } catch (err) {
        console.error('Checkout error:', err);
        res.status(500).json({ success: false, message: err.message });
    }
});




// API 1: Lấy điểm tích lũy (Gọi FUNCTION)
router.get('/loyalty/:userId', async (req, res) => {
    try {
        const pool = await poolPromise;

        const userId = req.params.userId;

        const startDate = req.query.start ? new Date(req.query.start) : null;
        const endDate = req.query.end ? new Date(req.query.end) : null;

        const result = await pool.request()
            .input('customer_id', sql.Int, userId)
            .input('start_date', sql.DateTime2, startDate)   
            .input('end_date', sql.DateTime2, endDate)      
            .query(`
                SELECT dbo.fn_CalculateLoyaltyPoints(
                    @customer_id,
                    @start_date,
                    @end_date
                ) AS Points
            `);

        res.json({
            success: true,
            points: result.recordset[0].Points,
            start_date: startDate,
            end_date: endDate
        });

    } catch (err) {
        console.error("Loyalty Error:", err);
        res.status(500).json({ success: false, message: err.message });
    }
});


// API 2: Lấy lịch sử đơn hàng (Gọi PROCEDURE)
router.get('/history/:userId', async (req, res) => {
    try {
        const pool = await poolPromise;
        // Gọi Stored Procedure
        const result = await pool.request()
            .input('UserID', sql.Int, req.params.userId)
            .execute('dbo.sp_GetCustomerHistory');
        
        res.json({ success: true, data: result.recordset });
    } catch (err) {
        res.status(500).json({ success: false, message: err.message });
    }
});

module.exports = router;

