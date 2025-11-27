USE BrewAndBite;
GO

-- =============================================
-- HÀM 1: Tính điểm tích lũy dự kiến (dựa trên lịch sử)
-- Yêu cầu: Dùng CURSOR, IF, LOOP
-- =============================================
CREATE OR ALTER FUNCTION dbo.fn_CalculateLoyaltyPoints
(
    @customer_id INT,
    @start_date DATETIME2 = NULL,
    @end_date DATETIME2 = NULL
)
RETURNS INT
AS
BEGIN
    DECLARE @total_points INT = 0;
    DECLARE @order_total DECIMAL(12,2);
    DECLARE @points_earned INT;
    DECLARE @current_order_id INT;
    
    -- Kiểm tra tham số
    IF @customer_id IS NULL OR @customer_id <= 0 RETURN 0;
    
    -- Mặc định 30 ngày gần nhất nếu NULL
    IF @start_date IS NULL SET @start_date = DATEADD(DAY, -30, GETDATE());
    IF @end_date IS NULL SET @end_date = GETDATE();
    
    IF NOT EXISTS (SELECT 1 FROM dbo.Customer WHERE Customer_ID = @customer_id) RETURN 0;
    
    -- Khai báo CURSOR duyệt qua các đơn hàng 'hoàn thành' trong bảng [Order]
    DECLARE order_cursor CURSOR FOR
        SELECT 
            o.Order_ID,
            ISNULL(o.Total_base_price, 0)
        FROM dbo.[Order] o
        WHERE o.Customer_ID = @customer_id
            AND o.Order_time BETWEEN @start_date AND @end_date
            AND o.Status = N'hoàn thành'
        ORDER BY o.Order_time;
    
    OPEN order_cursor;
    FETCH NEXT FROM order_cursor INTO @current_order_id, @order_total;
    
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Logic tính điểm: 10k = 1 điểm
        SET @points_earned = CAST(@order_total / 10000.0 AS INT);
        
        -- Logic thưởng thêm (IF): 
        -- Đơn > 200k thưởng 10 điểm
        IF @order_total >= 200000
            SET @points_earned = @points_earned + 10;
        
        -- Đơn > 500k thưởng thêm 30 điểm
        IF @order_total >= 500000
            SET @points_earned = @points_earned + 30;
        
        -- Cộng dồn (LOOP update)
        SET @total_points = @total_points + @points_earned;
        
        FETCH NEXT FROM order_cursor INTO @current_order_id, @order_total;
    END
    
    CLOSE order_cursor;
    DEALLOCATE order_cursor;
    
    RETURN @total_points;
END;
GO

-- =============================================
-- HÀM 2: Tính thực thu của đơn hàng (sau khi trừ Voucher)
-- Yêu cầu: Truy vấn dữ liệu từ bảng [Include] và [Use]
-- =============================================
IF OBJECT_ID('dbo.fn_CalculateOrderTotalWithDiscount', 'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_CalculateOrderTotalWithDiscount;
GO

CREATE FUNCTION dbo.fn_CalculateOrderTotalWithDiscount
(
    @order_id INT
)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @subtotal DECIMAL(12,2) = 0;
    DECLARE @discount_rate DECIMAL(5,2) = 0;
    DECLARE @discount_amount DECIMAL(12,2) = 0;
    DECLARE @final_total DECIMAL(12,2) = 0;
    DECLARE @voucher_id INT;
    DECLARE @voucher_valid BIT = 0;
    DECLARE @current_date DATE = CAST(GETDATE() AS DATE);
    
    -- 1. Kiểm tra tham số đầu vào
    IF @order_id IS NULL OR @order_id <= 0
        RETURN 0;
    
    -- 2. Kiểm tra đơn hàng có tồn tại không (Sửa: Bảng [Order])
    IF NOT EXISTS (SELECT 1 FROM dbo.[Order] WHERE Order_ID = @order_id)
        RETURN 0;
    
    -- 3. Tính tổng giá trị đơn hàng (Sửa: Bảng Include, Cột Quantity, Unit_price)
    SELECT @subtotal = SUM(Quantity * Unit_price)
    FROM dbo.Include
    WHERE Order_ID = @order_id;
    
    -- Nếu không có chi tiết đơn hàng, trả về 0
    IF @subtotal IS NULL
        RETURN 0;
    
    -- 4. Kiểm tra đơn hàng có sử dụng voucher không (Sửa: Bảng [Use])
    SELECT @voucher_id = Voucher_ID
    FROM dbo.[Use]
    WHERE Order_ID = @order_id;
    
    -- 5. Nếu có voucher, kiểm tra tính hợp lệ
    IF @voucher_id IS NOT NULL
    BEGIN
        SELECT 
            @discount_rate = Discount_rate,
            @voucher_valid = CASE 
                -- Logic cũ: Kiểm tra ngày hiện tại có nằm trong khoảng hiệu lực
                WHEN @current_date BETWEEN Validity_start AND Validity_end THEN 1
                ELSE 0
            END
        FROM dbo.Voucher
        WHERE Voucher_ID = @voucher_id;
        
        -- Nếu voucher hợp lệ, tính số tiền giảm giá
        IF @voucher_valid = 1 AND @discount_rate > 0
        BEGIN
            SET @discount_amount = @subtotal * @discount_rate / 100.0;
            
            -- [LOGIC CŨ CỦA BẠN] Giới hạn số tiền giảm tối đa là 50% giá trị đơn hàng
            IF @discount_amount > @subtotal * 0.5
            BEGIN
                SET @discount_amount = @subtotal * 0.5;
            END
        END
    END
    
    -- 6. Tính tổng cuối cùng
    SET @final_total = @subtotal - @discount_amount;
    
    -- Đảm bảo tổng không âm
    IF @final_total < 0
        SET @final_total = 0;
    
    RETURN @final_total;
END;
GO