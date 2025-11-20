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

        const items = result.recordset || [];
        const cartId = items[0]?.order_id || null;
        
        // Lấy thông tin voucher nếu có
        let voucherInfo = null;
        if (cartId) {
            const orderResult = await pool.request()
                .input('order_id', sql.Int, cartId)
                .query(`
                    SELECT o.voucher_id, v.name AS voucher_code, v.discount_rate
                    FROM dbo.Orders o
                    LEFT JOIN dbo.Voucher v ON o.voucher_id = v.voucher_id
                    WHERE o.order_id = @order_id
                `);
            
            if (orderResult.recordset.length > 0 && orderResult.recordset[0].voucher_id) {
                voucherInfo = {
                    voucher_id: orderResult.recordset[0].voucher_id,
                    voucher_code: orderResult.recordset[0].voucher_code,
                    discount_rate: Number(orderResult.recordset[0].discount_rate || 0)
                };
            }
        }
        
        const summary = items.reduce((acc, item) => {
            acc.totalItems += item.quantity;
            acc.subtotal += Number(item.line_total || 0);
            return acc;
        }, { totalItems: 0, subtotal: 0 });
        
        // Tính giá sau giảm
        if (voucherInfo && voucherInfo.discount_rate > 0) {
            summary.discount = summary.subtotal * (voucherInfo.discount_rate / 100);
            summary.total = summary.subtotal - summary.discount;
        } else {
            summary.discount = 0;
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

