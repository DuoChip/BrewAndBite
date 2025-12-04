
// routes/products.js
const express = require('express'); // <<< THÊM DÒNG NÀY VÀO ĐẦU FILE
const router = express.Router();
const { poolPromise, sql } = require('../db');

// Map trạng thái từ Frontend -> Database (Tiếng Việt)
const statusMap = {
    'available': 'Đang bán',
    'out_of_stock': 'Hết hàng',
    'discontinued': 'Ngừng kinh doanh'
};

// GET: Lấy danh sách sản phẩm (Search)
router.get('/', async (req, res) => {
     res.setHeader('Cache-Control', 'no-cache, no-store, must-revalidate');
        res.setHeader('Pragma', 'no-cache');
        res.setHeader('Expires', '0')

    try {
        const { product_name, status, min_price, max_price, branch_id } = req.query;

        const pool = await poolPromise;
        const request = pool.request();
        
        
        if (product_name) request.input('product_name', sql.NVarChar(150), product_name);
        if (status) request.input('status', sql.NVarChar(20), statusMap[status] || status);
        if (min_price) request.input('min_price', sql.Decimal(10, 2), parseFloat(min_price));
        if (max_price) request.input('max_price', sql.Decimal(10, 2), parseFloat(max_price));
        if (branch_id && !isNaN(parseInt(branch_id))) {
          request.input('branch_id', sql.Int, parseInt(branch_id));
        } else {
            // Nếu không có branch_id, truyền NULL rõ ràng (dù mặc định SP là NULL)
            request.input('branch_id', sql.Int, null);
        }
        
        // Gọi SP sp_SearchProducts (Trả về Product_Name, Base_price...)
        const result = await request.execute('sp_SearchProducts');
        
        res.json({ success: true, data: result.recordset });
    } catch (err) {
        console.error('Lỗi lấy danh sách:', err);
        res.status(500).json({ success: false, message: err.message });
    }
});

router.get('/category-counts', async (req, res) => {
    try {
        const pool = await poolPromise;
        
        const result = await pool.request().query(`
            SELECT 
                dbo.fn_Count_Products_Cursor('ALL')      AS all_count,
                dbo.fn_Count_Products_Cursor(N'Cà phê')  AS coffee_count,
                dbo.fn_Count_Products_Cursor(N'Trà sữa') AS milk_count,
                dbo.fn_Count_Products_Cursor(N'Trà')     AS tea_count,
                dbo.fn_Count_Products_Cursor(N'Sinh tố')  AS juice_count,
                dbo.fn_Count_Products_Cursor(N'Đồ ngọt')    AS dessert_count
        `);

        // Trả về dòng đầu tiên chứa các cột count
        res.json({
            success: true,
            data: result.recordset[0]
        });

    } catch (err) {
        console.error('Category Count Error:', err);
        res.status(500).json({ success: false, message: err.message });
    }
});

// GET: Lấy chi tiết 1 sản phẩm (Dùng cho Edit Form)
router.get('/:id', async (req, res) => {
    try {
        const productId = parseInt(req.params.id);
        const pool = await poolPromise;
        
        // [SỬA QUERY]: Bỏ @branch_id, thay bằng SUM(Stock_Quantity)
        // Vì Admin cần xem tổng số lượng đang có trong hệ thống
        const result = await pool.request()
            .input('product_id', sql.Int, productId)
            .query(`
                SELECT 
                    p.*,
                    (
                        SELECT ISNULL(SUM(Stock_Quantity), 0)
                        FROM dbo.Offer 
                        WHERE Product_ID = p.Product_ID
                    ) AS Stock_Quantity
                FROM dbo.Product p
                WHERE p.Product_ID = @product_id
            `);
        
        if (result.recordset.length === 0) {
            return res.status(404).json({ success: false, message: 'Không tìm thấy sản phẩm' });
        }
    
        const product = result.recordset[0];
        const statusReverseMap = {
            'Đang bán': 'available',
            'Hết hàng': 'out_of_stock',
            'Ngừng kinh doanh': 'discontinued'
        };
        product.status_key = statusReverseMap[product.Status] || 'available';

        res.json({ success: true, data: product });
    } catch (err) {
        console.error('Lỗi lấy chi tiết sản phẩm:', err);
        res.status(500).json({ success: false, message: err.message });
    }
});

// POST: Thêm sản phẩm
router.post('/', async (req, res) => {
    try {
        const { name, description, base_price, status, user_id, branch_ids, stock } = req.body;

        // Chuyển đổi dữ liệu
        const dbStatus = statusMap[status] || 'Đang bán'; 
        // Chuyển mảng branch_ids [1, 2] thành chuỗi "1,2" hoặc "ALL"
        let branchListStr = 'ALL';
        if (Array.isArray(branch_ids) && branch_ids.length > 0) {
             branchListStr = branch_ids.join(',');
        } else if (typeof branch_ids === 'string') {
             branchListStr = branch_ids; // Trường hợp frontend gửi chuỗi sẵn
        }

        const pool = await poolPromise;
        const request = pool.request();
        
        request.input('name', sql.NVarChar(150), name);
        request.input('description', sql.NVarChar(sql.MAX), description || null);
        request.input('base_price', sql.Decimal(10, 2), parseFloat(base_price));
        request.input('status', sql.NVarChar(20), dbStatus);
        request.input('user_id', sql.Int, user_id);
        request.input('branch_list', sql.NVarChar(sql.MAX), branchListStr);
        request.input('stock', sql.Int, parseInt(stock) || 100);
        
        const result = await request.execute('sp_Add_Product'); 
        
        res.json({ 
            success: true, 
            message: 'Thêm sản phẩm thành công',
            newId: result.recordset?.[0]?.new_product_id
        });
    } catch (err) {
        console.error('Lỗi thêm sản phẩm:', err);
        res.status(400).json({ success: false, message: err.message });
    }
});

// PUT: Cập nhật sản phẩm
router.put('/:id', async (req, res) => {
    try {
        const { name, description, base_price, status, user_id, branch_list, stock } = req.body;
        
        const dbStatus = statusMap[status] || 'Đang bán';
        let branchListStr = branch_list || null;
        if (branch_list) {
             branchListStr = (Array.isArray(branch_list) && branch_list.length > 0) ? branch_list.join(',') : 'ALL';
        }

        const pool = await poolPromise;
        const request = pool.request();
        
        request.input('product_id', sql.Int, parseInt(req.params.id));
        request.input('name', sql.NVarChar(150), name);
        request.input('description', sql.NVarChar(sql.MAX), description);
        request.input('base_price', sql.Decimal(10, 2), base_price);
        request.input('status', sql.NVarChar(20), dbStatus);
        request.input('user_id', sql.Int, user_id);
        request.input('branch_list', sql.NVarChar(sql.MAX), branchListStr);
        if (stock !== undefined && stock !== null && stock !== '') {
            request.input('stock', sql.Int, parseInt(stock));
        }
        
        await request.execute('sp_Update_Product');
        
        res.json({ success: true, message: 'Cập nhật thành công' });
    } catch (err) {
        console.error('Lỗi cập nhật:', err);
        res.status(400).json({ success: false, message: err.message });
    }
});

// DELETE: Xóa sản phẩm
router.delete('/:id', async (req, res) => {
    try {
        // Cần user_id để trigger cho phép xóa. 
        // Vì method DELETE không có body chuẩn, thường gửi qua query hoặc header. 
        // Nhưng để đơn giản cho BTL, ta hardcode hoặc giả lập user_id từ session server (nếu có).
        // Ở đây giả sử Frontend gửi user_id qua query string: ?user_id=1000
        // Hoặc tạm thời dùng 1 ID admin mặc định nếu không có.
        const userId = req.query.user_id ? parseInt(req.query.user_id) : 1000; 
        
        const pool = await poolPromise;
        const request = pool.request();
        
        request.input('product_id', sql.Int, parseInt(req.params.id));
        request.input('user_id', sql.Int, userId);
        request.input('branch_list', sql.NVarChar(sql.MAX), 'ALL'); // Xóa khỏi tất cả
        
        await request.execute('sp_Delete_Product');
        
        res.json({ success: true, message: 'Xóa thành công' });
    } catch (err) {
        res.status(400).json({ success: false, message: err.message });
    }
});

module.exports = router;