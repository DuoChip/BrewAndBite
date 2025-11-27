const express = require('express');
const router = express.Router();
const { poolPromise, sql } = require('../db');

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
    const customerId = parseInt(req.query.customer_id || '0', 10);
    if (!customerId) {
        return res.status(400).json({ success: false, message: 'customer_id là bắt buộc' });
    }

    try {
        const pool = await poolPromise;
        const result = await pool.request()
            .input('customer_id', sql.Int, customerId)
            .execute('sp_Cart_GetItems');

        // SP này đã được viết để trả về alias lowercase (order_id, product_id...) nên không cần sửa map
        const items = result.recordset || [];
        const cartId = items[0]?.order_id || null;
        
        // [SỬA] Lấy thông tin voucher từ bảng [Use] thay vì bảng Order
        let voucherInfo = null;
        if (cartId) {
            const voucherResult = await pool.request()
                .input('order_id', sql.Int, cartId)
                .query(`
                    SELECT v.Voucher_ID, v.Name AS voucher_code, v.Discount_rate, u.Applied_Amount
                    FROM dbo.[Use] u
                    JOIN dbo.Voucher v ON u.Voucher_ID = v.Voucher_ID
                    WHERE u.Order_ID = @order_id
                `);
            
            if (voucherResult.recordset.length > 0) {
                const v = voucherResult.recordset[0];
                voucherInfo = {
                    voucher_id: v.Voucher_ID,
                    voucher_code: v.voucher_code, // DB lưu code ở cột Name
                    discount_rate: Number(v.Discount_rate || 0),
                    applied_amount: Number(v.Applied_Amount || 0)
                };
            }
        }
        
        let summary = { 
            totalItems: items.reduce((sum, item) => sum + item.quantity, 0),
            subtotal: items.reduce((sum, item) => sum + Number(item.line_total), 0),
            discount: 0,
            total: 0
        };

        if (cartId) {
            // Gọi Function vừa tạo để lấy Total chuẩn logic DB
            const totalRes = await pool.request()
                .input('order_id', sql.Int, cartId)
                .query('SELECT dbo.fn_CalculateOrderTotalWithDiscount(@order_id) AS final_total');
            
            summary.total = totalRes.recordset[0]?.final_total || summary.subtotal;
            
            // Tính ngược lại discount để hiển thị (Subtotal - Total = Discount)
            summary.discount = summary.subtotal - summary.total;
        } else {
            summary.total = summary.subtotal;
        }

        res.json({
            success: true,
            customerId,
            cartId,
            summary,
            items,
            voucher: voucherInfo
        });
    } catch (err) {
        console.error('Cart GET error:', err);
        res.status(500).json({ success: false, message: err.message || 'Lỗi lấy giỏ hàng' });
    }
});

// POST /api/cart/items
router.post('/items', async (req, res) => {
    const { customer_id, product_id, quantity, branch_id } = req.body;
    if (!customer_id || !product_id || !quantity) {
        return res.status(400).json({ success: false, message: 'Thiếu thông tin thêm vào giỏ' });
    }

    try {
        const pool = await poolPromise;
        await pool.request()
            .input('customer_id', sql.Int, customer_id)
            .input('product_id', sql.Int, product_id)
            .input('quantity', sql.Int, quantity)
            .input('branch_id', sql.Int, branch_id ?? null)
            .execute('sp_Cart_AddItem');

        res.json({ success: true, message: 'Đã thêm vào giỏ hàng' });
    } catch (err) {
        console.error('Cart add error:', err);
        res.status(400).json({ success: false, message: err.message || 'Lỗi thêm sản phẩm' });
    }
});

// PUT /api/cart/items/:itemKey
router.put('/items/:itemKey', async (req, res) => {
    const identifiers = parseItemKey(req.params.itemKey);
    const { quantity } = req.body;

    if (!identifiers || quantity === undefined) {
        return res.status(400).json({ success: false, message: 'Thiếu dữ liệu cập nhật' });
    }

    try {
        const pool = await poolPromise;
        await pool.request()
            .input('order_id', sql.Int, identifiers.orderId)
            .input('product_id', sql.Int, identifiers.productId)
            .input('branch_id', sql.Int, identifiers.branchId)
            .input('quantity', sql.Int, quantity)
            .execute('sp_Cart_UpdateItem');

        res.json({ success: true, message: 'Đã cập nhật giỏ hàng' });
    } catch (err) {
        console.error('Cart update error:', err);
        res.status(400).json({ success: false, message: err.message || 'Lỗi cập nhật giỏ hàng' });
    }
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

module.exports = router;