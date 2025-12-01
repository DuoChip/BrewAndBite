
// routes/user.js
const express = require('express'); // <<< THÊM DÒNG NÀY VÀO ĐẦU FILE
const router = express.Router();
const { poolPromise, sql } = require('../db');

// GET Profile (Lấy thông tin + SĐT)
router.get('/profile/:id', async (req, res) => {
    try {
        const pool = await poolPromise;
        
        // Query 1: Lấy thông tin User
        const userResult = await pool.request()
            .input('id', sql.Int, req.params.id)
            .query('SELECT User_ID, Email, First_Name, Last_Name, Role FROM [User] WHERE User_ID = @id');

        if (userResult.recordset.length === 0) {
            return res.json({ success: false, message: 'User not found' });
        }

        const userInfo = userResult.recordset[0];

        // Query 2: Lấy Số điện thoại từ bảng Phone_number
        const phoneResult = await pool.request()
            .input('id', sql.Int, req.params.id)
            .query('SELECT TOP 1 Phone_no_User FROM Phone_number WHERE User_ID = @id');

        // Gộp dữ liệu
        userInfo.Phone_no_User = phoneResult.recordset.length > 0 ? phoneResult.recordset[0].Phone_no_User : '';

        res.json({ success: true, data: userInfo });
    } catch (err) {
        res.status(500).json({ success: false, message: err.message });
    }
});

// POST Update Profile - API Cập nhật thông tin cá nhân (Xử lý cả bảng User và Phone_number)
router.post('/profile', async (req, res) => {
    const { user_id, first_name, last_name, phone } = req.body;
    
    // 1. Validate đầu vào
    if (!user_id) {
        return res.status(400).json({ success: false, message: 'Thiếu User ID (Lỗi Frontend)' });
    }

    const pool = await poolPromise;
    const transaction = new sql.Transaction(pool);

    try {
        await transaction.begin();

        // 2. Cập nhật bảng [User] (Tên họ)
        await transaction.request()
            .input('uid', sql.Int, user_id)
            .input('fname', sql.NVarChar, first_name)
            .input('lname', sql.NVarChar, last_name)
            .query(`
                UPDATE [User] 
                SET First_Name = @fname, Last_Name = @lname 
                WHERE User_ID = @uid
            `);

        // 3. Xử lý bảng [Phone_number]
        // Vì quan hệ 1-N (hoặc đa trị), cách an toàn nhất là Xóa cũ -> Thêm mới
        
        // B3.1: Xóa số cũ của user này
        await transaction.request()
            .input('uid', sql.Int, user_id)
            .query('DELETE FROM Phone_number WHERE User_ID = @uid');

        // B3.2: Thêm số mới (nếu có nhập)
        if (phone && phone.trim() !== '') {
            await transaction.request()
                .input('uid', sql.Int, user_id) // <--- Đây là chỗ bị lỗi NULL trước đó
                .input('phone', sql.NVarChar, phone)
                .query(`
                    INSERT INTO Phone_number (User_ID, Phone_no_User) 
                    VALUES (@uid, @phone)
                `);
        }

        await transaction.commit();
        res.json({ success: true, message: 'Cập nhật hồ sơ thành công!' });

    } catch (err) {
        if (transaction._begun) await transaction.rollback();
        console.error('Update Profile Error:', err);
        res.status(500).json({ success: false, message: 'Lỗi server: ' + err.message });
    }
});

// GET Addresses
router.get('/addresses/:id', async (req, res) => {
    try {
        const pool = await poolPromise;
        const result = await pool.request()
            .input('user_id', sql.Int, req.params.id)
            .execute('sp_Get_UserAddresses');
        res.json({ success: true, data: result.recordset });
    } catch (err) { res.status(500).json({ success: false, message: err.message }); }
});

// POST Add Address
router.post('/address', async (req, res) => {
    const { user_id, house, street, region_id } = req.body;
    try {
        const pool = await poolPromise;
        await pool.request()
            .input('user_id', sql.Int, user_id)
            .input('house_number', sql.NVarChar(50), house)
            .input('street_name', sql.NVarChar(150), street)
            .input('region_id', sql.Int, region_id)
            .execute('sp_Add_UserAddress');
        res.json({ success: true, message: 'Thêm địa chỉ thành công' });
    } catch (err) { res.status(500).json({ success: false, message: err.message }); }
});

// GET Regions (Để đổ vào dropdown chọn quận)
router.get('/regions', async (req, res) => {
    try {
        const pool = await poolPromise;
        const result = await pool.request().query('SELECT * FROM Region');
        res.json({ success: true, data: result.recordset });
    } catch (err) { res.status(500).json({ success: false, message: err.message }); }
});

module.exports = router;


// // Lấy điểm tích lũy (Gọi Function SQL)
// router.get('/loyalty/:userId', async (req, res) => {
//     try {
//         const pool = await poolPromise;
//         const result = await pool.request()
//             .input('uid', sql.Int, req.params.userId)
//             .query(`
//                 SELECT dbo.fn_CalculateLoyaltyPoints(
//                     (SELECT Customer_ID FROM dbo.Customer WHERE User_ID = @uid)
//                 ) AS Points
//             `);
        
//         // Nếu kết quả trả về null hoặc rỗng, mặc định là 0
//         const points = (result.recordset[0] && result.recordset[0].Points) ? result.recordset[0].Points : 0;
//         res.json({ success: true, points: points });
//     } catch (err) {
//         console.error("Loyalty Error:", err);
//         res.status(500).json({ success: false, message: err.message });
//     }
// });

router.get('/loyalty/:userId', async (req, res) => {
    try {
        const pool = await poolPromise;
        
        // Logic:
        // 1. Nhận @uid là User_ID từ Web gửi lên.
        // 2. Dùng subquery (SELECT Customer_ID...) để tìm ra mã khách hàng.
        // 3. Truyền mã khách hàng đó vào hàm dbo.fn_CalculateLoyaltyPoints.
        
        const result = await pool.request()
            .input('uid', sql.Int, req.params.userId)
            .query(`
                SELECT dbo.fn_CalculateLoyaltyPoints(
                    (SELECT Customer_ID FROM dbo.Customer WHERE User_ID = @uid)
                ) AS Points
            `);
        
        // Xử lý kết quả trả về (nếu null thì là 0)
        const points = (result.recordset[0] && result.recordset[0].Points) ? result.recordset[0].Points : 0;
        
        res.json({ success: true, points: points });
    } catch (err) {
        console.error("Loyalty Error:", err);
        res.status(500).json({ success: false, message: err.message });
    }
});

// Lấy lịch sử đơn hàng (Gọi Stored Procedure SQL)
router.get('/history/:userId', async (req, res) => {
    try {
        const pool = await poolPromise;
        const result = await pool.request()
            .input('UserID', sql.Int, req.params.userId)
            .execute('dbo.sp_GetCustomerHistory'); // Đảm bảo Procedure này đã được chạy trong SQL Server
        
        res.json({ success: true, data: result.recordset });
    } catch (err) {
        console.error("History Error:", err);
        res.status(500).json({ success: false, message: err.message });
    }
});

module.exports = router;