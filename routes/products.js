// =============================================
// File: routes/products.js
// Mô tả: API routes cho Products - gọi stored procedures
// =============================================

const express = require('express');
const router = express.Router();
const { poolPromise, sql } = require('../db');

// =============================================
// GET: Lấy danh sách sản phẩm (gọi sp_SearchProducts)
// =============================================
router.get('/', async (req, res) => {
    try {
        const { product_name, status, min_price, max_price, branch_id } = req.query;
        
        const pool = await poolPromise;
        const request = pool.request();
        
        // Thêm các tham số cho stored procedure
        if (product_name) {
            request.input('product_name', sql.NVarChar(150), product_name);
        }
        if (status) {
            request.input('status', sql.NVarChar(20), status);
        }
        if (min_price) {
            request.input('min_price', sql.Decimal(10, 2), parseFloat(min_price));
        }
        if (max_price) {
            request.input('max_price', sql.Decimal(10, 2), parseFloat(max_price));
        }
        if (branch_id) {
            request.input('branch_id', sql.Int, parseInt(branch_id));
        }
        
        const result = await request.execute('sp_SearchProducts');
        
        res.json({ 
            success: true, 
            data: result.recordset 
        });
    } catch (err) {
        console.error('Lỗi khi lấy danh sách sản phẩm:', err);
        res.status(500).json({ 
            success: false, 
            message: err.message || 'Lỗi server' 
        });
    }
});

// =============================================
// GET: Lấy thông tin một sản phẩm
// =============================================
router.get('/:id', async (req, res) => {
    try {
        const productId = parseInt(req.params.id);
        const pool = await poolPromise;
        
        const result = await pool.request()
            .input('product_id', sql.Int, productId)
            .query('SELECT * FROM dbo.Product WHERE product_id = @product_id');
        
        if (result.recordset.length === 0) {
            return res.status(404).json({ 
                success: false, 
                message: 'Không tìm thấy sản phẩm' 
            });
        }
        
        res.json({ 
            success: true, 
            data: result.recordset[0] 
        });
    } catch (err) {
        console.error('Lỗi:', err);
        res.status(500).json({ 
            success: false, 
            message: err.message || 'Lỗi server' 
        });
    }
});

// =============================================
// POST: Thêm sản phẩm mới (gọi sp_Product_Insert)
// =============================================
router.post('/', async (req, res) => {
    try {
        const { name, description, base_price, status } = req.body;
        
        const pool = await poolPromise;
        const request = pool.request();
        
        request.input('name', sql.NVarChar(150), name);
        request.input('description', sql.NVarChar(sql.MAX), description || null);
        request.input('base_price', sql.Decimal(10, 2), parseFloat(base_price));
        request.input('status', sql.NVarChar(20), status || 'available');
        
        const result = await request.execute('sp_Product_Insert');
        
        res.json({ 
            success: true, 
            message: 'Thêm sản phẩm thành công',
            newId: result.recordset[0]?.new_product_id || null
        });
    } catch (err) {
        console.error('Lỗi khi thêm sản phẩm:', err);
        res.status(400).json({ 
            success: false, 
            message: err.message || 'Lỗi khi thêm sản phẩm'
        });
    }
});

// =============================================
// PUT: Cập nhật sản phẩm (gọi sp_Product_Update)
// =============================================
router.put('/:id', async (req, res) => {
    try {
        const productId = parseInt(req.params.id);
        const { name, description, base_price, status } = req.body;
        
        const pool = await poolPromise;
        const request = pool.request();
        
        request.input('product_id', sql.Int, productId);
        request.input('name', sql.NVarChar(150), name || null);
        request.input('description', sql.NVarChar(sql.MAX), description || null);
        request.input('base_price', sql.Decimal(10, 2), base_price ? parseFloat(base_price) : null);
        request.input('status', sql.NVarChar(20), status || null);
        
        const result = await request.execute('sp_Product_Update');
        
        res.json({ 
            success: true, 
            message: 'Cập nhật sản phẩm thành công',
            updatedId: productId
        });
    } catch (err) {
        console.error('Lỗi khi cập nhật sản phẩm:', err);
        res.status(400).json({ 
            success: false, 
            message: err.message || 'Lỗi khi cập nhật sản phẩm'
        });
    }
});

// =============================================
// DELETE: Xóa sản phẩm (gọi sp_Product_Delete)
// =============================================
router.delete('/:id', async (req, res) => {
    try {
        const productId = parseInt(req.params.id);
        
        const pool = await poolPromise;
        const request = pool.request();
        
        request.input('product_id', sql.Int, productId);
        
        const result = await request.execute('sp_Product_Delete');
        
        res.json({ 
            success: true, 
            message: 'Xóa sản phẩm thành công',
            deletedId: productId
        });
    } catch (err) {
        console.error('Lỗi khi xóa sản phẩm:', err);
        res.status(400).json({ 
            success: false, 
            message: err.message || 'Lỗi khi xóa sản phẩm'
        });
    }
});

module.exports = router;

