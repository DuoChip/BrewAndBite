// File: utils/loyaltyHelper.js
const { poolPromise, sql } = require('../db');

/**
 * Hàm kiểm tra xem khách hàng có đủ điều kiện VIP trong tháng hiện tại không
 * @param {number} customerId - ID của khách hàng (User_ID)
 * @returns {Promise<boolean>} - True nếu là VIP, False nếu không
 */
async function checkVipStatus(customerId) {
    if (!customerId) return false;

    try {
        const pool = await poolPromise;
        const now = new Date();
        
        // Gọi Stored Procedure kiểm tra
        const result = await pool.request()
            .input('customer_id', sql.Int, parseInt(customerId))
            .input('month', sql.Int, now.getMonth() + 1)
            .input('year', sql.Int, now.getFullYear())
            .input('spending_threshold', sql.Decimal(18, 2), 1000000) // Mốc 1 triệu
            .execute('dbo.sp_CheckLoyaltyEligibility');

        // Nếu SP trả về kết quả -> Đủ điều kiện VIP
        return result.recordset.length > 0;
    } catch (err) {
        console.error("Lỗi check VIP:", err.message);
        return false; // Gặp lỗi thì coi như không VIP để an toàn
    }
}

module.exports = { checkVipStatus };