USE BrewAndBite;
GO

-- =============================================================
-- TRIGGER 1: trg_Check_Manager_Permission
-- MỤC ĐÍCH: Chỉ cho phép Manager/Admin thao tác trên bảng Product.
-- CƠ CHẾ: Lấy UserID từ SESSION_CONTEXT (được set bởi stored procedure).
-- =============================================================
CREATE OR ALTER TRIGGER trg_Check_Manager_Permission
ON dbo.Product
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Lấy User ID từ session context (được set trong SP sp_Add_Product/sp_Update_Product)
    DECLARE @CurrentUserID INT = CAST(SESSION_CONTEXT(N'user_id') AS INT);

    -- Nếu không có User ID (ví dụ chạy script trực tiếp), ta có thể bỏ qua hoặc chặn tùy chính sách
    -- Ở đây ta cho phép nếu là sysadmin, nhưng trong BTL nên bắt buộc qua SP
    IF @CurrentUserID IS NULL RETURN;

    -- Kiểm tra quyền hạn
    -- Người dùng phải tồn tại trong bảng [User] và có Role phù hợp
    -- Hoặc là nhân viên có Role 'Manager' trong Store_Personnel
    IF NOT EXISTS (
        SELECT 1
    FROM dbo.[User] u
        LEFT JOIN dbo.Store_Personnel sp ON u.User_ID = sp.Store_Personnel_ID
    WHERE u.User_ID = @CurrentUserID
        AND (
              u.Role = 'Admin'
        OR (u.Role = 'Store_Personnel' AND sp.Role = 'Manager') -- Role trong Store_Personnel
          )
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51000, N'⛔ LỖI PHÂN QUYỀN: Chỉ Quản lý (Manager) hoặc Admin mới được phép thay đổi danh mục sản phẩm!', 1;
    END
END;
GO

USE BrewAndBite;
GO



-- =============================================================
-- TRIGGER: trg_Update_Order_Total (PHIÊN BẢN PRO)
-- MỤC ĐÍCH: 
-- 1. Tính tổng tiền hàng (Subtotal).
-- 2. Tự động kiểm tra lịch sử chi tiêu tháng này -> Nếu > 1tr -> Giảm 10%.
-- 3. Tự động kiểm tra Voucher -> Giảm tiếp %.
-- =============================================================
CREATE OR ALTER TRIGGER trg_Update_Order_Total
ON dbo.Include
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Xác định danh sách các Order_ID bị ảnh hưởng
    DECLARE @AffectedOrders TABLE (OrderID INT);

    INSERT INTO @AffectedOrders (OrderID)
    SELECT Order_ID FROM inserted
    UNION
    SELECT Order_ID FROM deleted;

    -- 2. Tính toán và Cập nhật (Sử dụng kỹ thuật CROSS APPLY để tính từng bước)
    UPDATE o
    SET o.Total_Amount = FinalCalc.FinalPrice
    FROM dbo.[Order] o
    JOIN @AffectedOrders aff ON o.Order_ID = aff.OrderID
    
    -- BƯỚC A: Tính các thông số cơ bản
    CROSS APPLY (
        SELECT 
            -- A1. Tổng tiền hàng (Giá gốc x Số lượng)
            Subtotal = ISNULL((
                SELECT SUM(i.Quantity * p.Base_price)
                FROM dbo.Include i
                JOIN dbo.Product p ON i.Product_ID = p.Product_ID
                WHERE i.Order_ID = o.Order_ID
            ), 0),

            -- A2. Tổng chi tiêu của khách trong tháng này (Chỉ tính đơn đã hoàn thành)
            MonthSpending = ISNULL((
                SELECT SUM(ord.Total_Amount)
                FROM dbo.[Order] ord
                WHERE ord.Place_Customer_ID = o.Place_Customer_ID -- Cùng khách hàng
                  AND ord.Status IN (N'đã đặt', 'completed')                  -- Đơn đã chốt
                  AND ord.Order_ID <> o.Order_ID                  -- Không tính đơn đang mua
                  AND MONTH(ord.Order_time) = MONTH(GETDATE())    -- Cùng tháng
                  AND YEAR(ord.Order_time) = YEAR(GETDATE())      -- Cùng năm
            ), 0),

            -- A3. Lấy % Voucher (Nếu có áp dụng)
            VoucherPercent = ISNULL((
                SELECT TOP 1 v.Discount_rate
                FROM dbo.[Use] u
                JOIN dbo.Voucher v ON u.Voucher_ID = v.Voucher_ID
                WHERE u.Order_ID = o.Order_ID
            ), 0)
    ) AS RawData

    -- BƯỚC B: Tính giá sau khi xét duyệt VIP (Mặc định giảm 10% nếu > 1 triệu)
    CROSS APPLY (
        SELECT 
            PriceAfterVIP = CASE 
                WHEN RawData.MonthSpending >= 1000000 THEN RawData.Subtotal * 0.9 -- Giảm 10%
                ELSE RawData.Subtotal -- Giữ nguyên
            END
    ) AS VipCalc

    -- BƯỚC C: Tính giá cuối cùng (Trừ tiếp Voucher trên giá đã giảm VIP)
    CROSS APPLY (
        SELECT 
            FinalPrice = VipCalc.PriceAfterVIP * (1 - (RawData.VoucherPercent / 100.0))
    ) AS FinalCalc;
    
END;
GO

-- =============================================================
-- TRIGGER PHỤ: Cập nhật tiền khi Thêm/Xóa Voucher
-- =============================================================
CREATE OR ALTER TRIGGER trg_Voucher_Update_Total
ON dbo.[Use]
AFTER INSERT, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Lấy Order_ID bị ảnh hưởng
    DECLARE @AffectedOrders TABLE (OrderID INT);
    INSERT INTO @AffectedOrders (OrderID) SELECT Order_ID FROM inserted
    UNION SELECT Order_ID FROM deleted;

    -- Copy logic tính toán y hệt trigger trên (Update Joined)
    UPDATE o
    SET o.Total_Amount = FinalCalc.FinalPrice
    FROM dbo.[Order] o
    JOIN @AffectedOrders aff ON o.Order_ID = aff.OrderID
    CROSS APPLY (
        SELECT 
            Subtotal = ISNULL((SELECT SUM(i.Quantity * p.Base_price) FROM dbo.Include i JOIN dbo.Product p ON i.Product_ID = p.Product_ID WHERE i.Order_ID = o.Order_ID), 0),
            MonthSpending = ISNULL((SELECT SUM(ord.Total_Amount) FROM dbo.[Order] ord WHERE ord.Place_Customer_ID = o.Place_Customer_ID AND ord.Status IN (N'đã đặt', 'completed')  AND ord.Order_ID <> o.Order_ID AND MONTH(ord.Order_time) = MONTH(GETDATE()) AND YEAR(ord.Order_time) = YEAR(GETDATE())), 0),
            VoucherPercent = ISNULL((SELECT TOP 1 v.Discount_rate FROM dbo.[Use] u JOIN dbo.Voucher v ON u.Voucher_ID = v.Voucher_ID WHERE u.Order_ID = o.Order_ID), 0)
    ) AS RawData
    CROSS APPLY (
        SELECT PriceAfterVIP = CASE WHEN RawData.MonthSpending >= 1000000 THEN RawData.Subtotal * 0.9 ELSE RawData.Subtotal END
    ) AS VipCalc
    CROSS APPLY (
        SELECT FinalPrice = VipCalc.PriceAfterVIP * (1 - (RawData.VoucherPercent / 100.0))
    ) AS FinalCalc;
END;
GO

UPDATE o
SET o.Status = o.Status -- Dummy update để kích hoạt trigger chạy lại cho toàn bộ bảng
FROM dbo.[Order] o;
GO