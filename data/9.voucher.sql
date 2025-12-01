USE BrewAndBite;
GO

-- =============================================
-- 1. SP_ApplyVoucher
-- Áp dụng voucher cho đơn hàng
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_ApplyVoucher
    @order_id INT,
    @voucher_code NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    
    -- 1. Validation cơ bản
    IF @order_id IS NULL OR @order_id <= 0
        THROW 52000, N'Voucher error: Order_ID không hợp lệ.', 1;
    
    IF @voucher_code IS NULL OR LTRIM(RTRIM(@voucher_code)) = ''
        THROW 52001, N'Voucher error: Mã voucher không được để trống.', 1;
    
    -- 2. Kiểm tra đơn hàng tồn tại
    IF NOT EXISTS (SELECT 1 FROM dbo.[Order] WHERE Order_ID = @order_id)
        THROW 52002, N'Voucher error: Đơn hàng không tồn tại.', 1;
    
    -- 3. Tìm thông tin voucher (Sửa tên cột cho khớp Schema mới)
    DECLARE @voucher_id INT;
    DECLARE @discount_rate DECIMAL(5,2);
    DECLARE @validity_start DATE;
    DECLARE @validity_end DATE;
    
    SELECT 
        @voucher_id = Voucher_ID,
        @discount_rate = Discount_rate,
        @validity_start = Validity_Start_date, -- [SỬA] Tên cột mới
        @validity_end = Validity_End_date      -- [SỬA] Tên cột mới
    FROM dbo.Voucher
    WHERE UPPER(LTRIM(RTRIM(Name))) = UPPER(LTRIM(RTRIM(@voucher_code)));
    
    IF @voucher_id IS NULL
        THROW 52003, N'Voucher error: Mã voucher không tồn tại.', 1;
    
    -- 4. Kiểm tra hiệu lực ngày
    IF @validity_start IS NOT NULL AND @validity_end IS NOT NULL
    BEGIN
        DECLARE @today DATE = CAST(GETDATE() AS DATE);
        IF @today < @validity_start
            THROW 52004, N'Voucher error: Mã voucher chưa có hiệu lực.', 1;
        IF @today > @validity_end
            THROW 52005, N'Voucher error: Mã voucher đã hết hạn.', 1;
    END
    
    -- 5. Kiểm tra đơn hàng đã dùng voucher chưa (Bảng [Use])
    IF EXISTS (SELECT 1 FROM dbo.[Use] WHERE Order_ID = @order_id)
        THROW 52006, N'Voucher error: Đơn hàng đã có mã giảm giá. Vui lòng xóa mã cũ trước.', 1;
    
    -- 6. Tính toán số tiền được giảm
    -- [SỬA QUAN TRỌNG] Vì bảng Order không còn Total_base_price, phải tính tổng từ Include & Product
    DECLARE @total_price DECIMAL(12,2) = 0;
    
    SELECT @total_price = SUM(i.Quantity * p.Base_price)
    FROM dbo.Include i
    JOIN dbo.Product p ON i.Product_ID = p.Product_ID
    WHERE i.Order_ID = @order_id;

    -- Nếu đơn hàng rỗng
    IF @total_price IS NULL SET @total_price = 0;

    DECLARE @applied_amount DECIMAL(10,2) = 0;
    
    -- Logic: Giảm theo % (Discount_rate)
    SET @applied_amount = (@total_price * @discount_rate) / 100.0;

    -- 7. Áp dụng voucher
    -- [SỬA] Bảng [Use] mới chỉ có (Order_ID, Voucher_ID), không lưu Applied_Amount
    INSERT INTO dbo.[Use] (Order_ID, Voucher_ID)
    VALUES (@order_id, @voucher_id);
    
    -- Trả về kết quả cho Frontend (Frontend cần biết applied_amount để hiển thị)
    SELECT 
        @voucher_id AS voucher_id,
        @voucher_code AS voucher_code,
        @discount_rate AS discount_rate,
        @applied_amount AS applied_amount, -- Tính on-the-fly trả về
        N'Voucher đã được áp dụng thành công' AS message;
END;
GO

-- =============================================
-- 2. SP_RemoveVoucher
-- Xóa voucher khỏi đơn hàng
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_RemoveVoucher
    @order_id INT
AS
BEGIN
    SET NOCOUNT ON;
    
    IF @order_id IS NULL OR @order_id <= 0
        THROW 52010, N'Voucher error: Order_ID không hợp lệ.', 1;
    
    -- Kiểm tra trong bảng [Use]
    IF NOT EXISTS (SELECT 1 FROM dbo.[Use] WHERE Order_ID = @order_id)
        THROW 52011, N'Voucher error: Đơn hàng này chưa áp dụng voucher nào.', 1;
    
    -- Xóa khỏi bảng [Use]
    DELETE FROM dbo.[Use]
    WHERE Order_ID = @order_id;
    
    SELECT N'Voucher đã được xóa khỏi đơn hàng' AS message;
END;
GO

-- =============================================
-- 3. SP_GetVoucherInfo
-- Lấy thông tin voucher
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_GetVoucherInfo
    @voucher_code NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    
    IF @voucher_code IS NULL OR LTRIM(RTRIM(@voucher_code)) = ''
        THROW 52020, N'Voucher error: Mã voucher không được để trống.', 1;
    
    -- [SỬA] Cập nhật tên cột (Condition, Validity_Start_date...)
    SELECT 
        Voucher_ID,
        Name AS Voucher_Code,
        Discount_rate,
        Condition AS condition_text, -- Alias để khớp frontend cũ
        Validity_Start_date AS validity_start,
        Validity_End_date AS validity_end,
        CASE 
            WHEN Validity_Start_date IS NOT NULL AND Validity_End_date IS NOT NULL THEN
                CASE 
                    WHEN CAST(GETDATE() AS DATE) < Validity_Start_date THEN N'Chưa có hiệu lực'
                    WHEN CAST(GETDATE() AS DATE) > Validity_End_date THEN N'Đã hết hạn'
                    ELSE N'Còn hiệu lực'
                END
            ELSE N'Còn hiệu lực'
        END AS Status
    FROM dbo.Voucher
    WHERE UPPER(LTRIM(RTRIM(Name))) = UPPER(LTRIM(RTRIM(@voucher_code)));
    
    IF @@ROWCOUNT = 0
        THROW 52021, N'Voucher error: Mã voucher không tồn tại.', 1;
END;
GO

-- =========================================================
-- 4. SP_CheckLoyaltyEligibility
-- Kiểm tra chi tiêu khách hàng để áp dụng thêm 10% giảm giá
-- =========================================================

IF OBJECT_ID('dbo.sp_CheckLoyaltyEligibility', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_CheckLoyaltyEligibility;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CheckLoyaltyEligibility
(
    @customer_id INT,
    @month INT,
    @year INT,
    @spending_threshold DECIMAL(18,2) = 1000000
)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        YEAR(o.Order_time) AS [Year],
        MONTH(o.Order_time) AS [Month],
        COUNT(DISTINCT o.Order_ID) AS Total_Orders,

        -- [SỬA LỖI]: Chia 100.0 để ra phần trăm (VD: 10/100 = 0.1)
        -- Và bỏ JOIN Payment để tránh mất dữ liệu
        SUM(
            (i.Quantity * p.Base_price) * (1 - ISNULL(v.Discount_rate, 0) / 100.0)
        ) AS Total_Spent_After_Discount,

        N'ĐẠT CHỈ TIÊU - GIẢM THÊM 10%' AS Eligibility_Message

    FROM dbo.[Order] o
    JOIN dbo.Include i ON o.Order_ID = i.Order_ID
    JOIN dbo.Product p ON i.Product_ID = p.Product_ID
    
    LEFT JOIN dbo.[Use] u ON o.Order_ID = u.Order_ID
    LEFT JOIN dbo.Voucher v ON u.Voucher_ID = v.Voucher_ID

    WHERE o.Place_Customer_ID = @customer_id
      AND MONTH(o.Order_time) = @month
      AND YEAR(o.Order_time) = @year
      AND o.Status IN (N'đã đặt', 'completed') -- Chỉ cần đã đặt là tính

    GROUP BY 
        YEAR(o.Order_time), 
        MONTH(o.Order_time)

    HAVING SUM((i.Quantity * p.Base_price) * (1 - ISNULL(v.Discount_rate, 0) / 100.0)) >= @spending_threshold

    ORDER BY Total_Spent_After_Discount DESC;
END
GO

-- =========================================================
-- 5. SP_GetLoyaltyProgress
-- Lấy tổng chi tiêu hiện tại để vẽ Progress Bar
-- =========================================================

IF OBJECT_ID('dbo.sp_GetLoyaltyProgress', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_GetLoyaltyProgress;
GO

CREATE OR ALTER PROCEDURE dbo.sp_GetLoyaltyProgress
(
    @customer_id INT,
    @month INT,
    @year INT
)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        ISNULL(SUM(
            -- Tính tiền sau giảm giá
            (i.Quantity * p.Base_price) * (1 - ISNULL(v.Discount_rate, 0) / 100.0)
        ), 0) AS Current_Spending

    FROM dbo.[Order] o
    JOIN dbo.Include i ON o.Order_ID = i.Order_ID
    JOIN dbo.Product p ON i.Product_ID = p.Product_ID
    
    -- [SỬA LỖI QUAN TRỌNG]: BỎ JOIN Payment và Paid_by
    -- Vì đơn hàng trên web chưa sinh ra record thanh toán, dùng INNER JOIN sẽ mất dữ liệu.
    -- Chỉ cần check Status của Order là đủ.
    
    LEFT JOIN dbo.[Use] u ON o.Order_ID = u.Order_ID
    LEFT JOIN dbo.Voucher v ON u.Voucher_ID = v.Voucher_ID

    WHERE o.Place_Customer_ID = @customer_id
      AND MONTH(o.Order_time) = @month
      AND YEAR(o.Order_time) = @year
      AND o.Status IN (N'đã đặt', 'completed');
END
GO