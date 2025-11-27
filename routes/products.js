const express = require('express');
const router = express.Router();
const { poolPromise, sql } = require('../db');

const statusMap = {
    'available': 'Đang bán',
    'out_of_stock': 'Hết hàng',
    'discontinued': 'Ngừng kinh doanh'
};

// GET: Lấy danh sách sản phẩm
router.get('/', async (req, res) => {
    try {
        const { product_name, status, min_price, max_price, branch_id } = req.query;
        
        const pool = await poolPromise;
        const request = pool.request();
        
        // Input cho sp_SearchProducts
        if (product_name) request.input('product_name', sql.NVarChar(150), product_name);
        if (status) request.input('status', sql.NVarChar(20), status);
        if (min_price) request.input('min_price', sql.Decimal(10, 2), parseFloat(min_price));
        if (max_price) request.input('max_price', sql.Decimal(10, 2), parseFloat(max_price));
        if (branch_id) request.input('branch_id', sql.Int, parseInt(branch_id));
        
        const result = await request.execute('sp_SearchProducts');
        
        res.json({ success: true, data: result.recordset });
    } catch (err) {
        console.error('Lỗi khi lấy danh sách sản phẩm:', err);
        res.status(500).json({ success: false, message: err.message });
    }
});

// GET: Lấy thông tin một sản phẩm
router.get('/:id', async (req, res) => {
    try {
        const productId = parseInt(req.params.id);
        const pool = await poolPromise;
        
        const result = await pool.request()
            .input('product_id', sql.Int, productId)
            .query('SELECT * FROM dbo.Product WHERE Product_ID = @product_id');
        
        if (result.recordset.length === 0) {
            return res.status(404).json({ success: false, message: 'Không tìm thấy sản phẩm' });
        }
        
        res.json({ success: true, data: result.recordset[0] });
    } catch (err) {
        res.status(500).json({ success: false, message: err.message });
    }
});

// POST: Thêm sản phẩm mới
router.post('/', async (req, res) => {
    try {
        const { name, description, base_price, status, user_id, branch_ids } = req.body;

        const dbStatus = statusMap[status] || 'Đang bán'; 
        
        // Logic cũ của bạn: Chuyển mảng thành chuỗi cho SP
        const branchListStr = (branch_ids && branch_ids.length > 0) ? branch_ids.join(',') : 'ALL';

        const pool = await poolPromise;
        const request = pool.request();
        
        // Map đúng tham số cho sp_Add_Product trong DB
        request.input('name', sql.NVarChar(150), name);
        request.input('description', sql.NVarChar(sql.MAX), description || null);
        request.input('base_price', sql.Decimal(10, 2), parseFloat(base_price));
        request.input('status', sql.NVarChar(20), dbStatus);
        request.input('user_id', sql.Int, user_id); // DB cần Last_modified_by
        request.input('branch_list', sql.NVarChar(sql.MAX), branchListStr); 
        
        const result = await request.execute('sp_Add_Product'); 
        
        res.json({ 
            success: true, 
            message: 'Thêm sản phẩm thành công',
            newId: result.recordset[0]?.new_product_id
        });
    } catch (err) {
        console.error('Lỗi khi thêm sản phẩm:', err);
        res.status(400).json({ success: false, message: err.message });
    }
});

// PUT: Cập nhật sản phẩm
router.put('/:id', async (req, res) => {
    try {
        const { name, description, base_price, status, user_id, branch_ids } = req.body;
        const branchListStr = (branch_ids && branch_ids.length > 0) ? branch_ids.join(',') : null;
        const dbStatus = statusMap[status] || 'Đang bán';
        const pool = await poolPromise;
        const request = pool.request();
        
        request.input('product_id', sql.Int, parseInt(req.params.id));
        request.input('name', sql.NVarChar(150), name);
        request.input('description', sql.NVarChar(sql.MAX), description);
        request.input('base_price', sql.Decimal(10, 2), base_price);
        request.input('status', sql.NVarChar(20), dbStatus);
        request.input('user_id', sql.Int, user_id);
        request.input('branch_list', sql.NVarChar(sql.MAX), branchListStr);
        
        await request.execute('sp_Update_Product');
        
        res.json({ success: true, message: 'Cập nhật thành công' });
    } catch (err) {
        res.status(400).json({ success: false, message: err.message });
    }
});

// DELETE: Xóa sản phẩm
router.delete('/:id', async (req, res) => {
    try {
        const branchListStr = req.body.branch_ids ? req.body.branch_ids.join(',') : 'ALL';

        const pool = await poolPromise;
        const request = pool.request();
        
        request.input('product_id', sql.Int, parseInt(req.params.id));
        request.input('branch_list', sql.NVarChar(sql.MAX), branchListStr);
        
        await request.execute('sp_Delete_Product');
        
        res.json({ success: true, message: 'Xóa thành công' });
    } catch (err) {
        res.status(400).json({ success: false, message: err.message });
    }
});

module.exports = router;