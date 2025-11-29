USE BrewAndBite;
GO

-- =============================================
-- HÀM 1: Tính điểm tích lũy dự kiến
-- Sửa đổi: JOIN với bảng Product để lấy Base_price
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
    
    -- Mặc định 30 ngày gần nhất
    IF @start_date IS NULL SET @start_date = DATEADD(DAY, -30, GETDATE());
    IF @end_date IS NULL SET @end_date = GETDATE();
    
    IF NOT EXISTS (SELECT 1 FROM dbo.Customer WHERE Customer_ID = @customer_id) RETURN 0;
    
    -- Khai báo CURSOR
    DECLARE order_cursor CURSOR FOR
        SELECT 
            o.Order_ID,
            -- [SỬA] Tính tổng tiền bằng cách JOIN Include và Product
            ISNULL((
                SELECT SUM(i.Quantity * p.Base_price) 
                FROM dbo.Include i
                JOIN dbo.Product p ON i.Product_ID = p.Product_ID
                WHERE i.Order_ID = o.Order_ID
            ), 0) AS order_total
        FROM dbo.[Order] o
        WHERE o.Place_Customer_ID = @customer_id
            AND o.Order_time BETWEEN @start_date AND @end_date
            AND o.Status = N'hoàn thành'
        ORDER BY o.Order_time;
    
    OPEN order_cursor;
    FETCH NEXT FROM order_cursor INTO @current_order_id, @order_total;
    
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Logic tính điểm: 10k = 1 điểm
        SET @points_earned = CAST(@order_total / 10000.0 AS INT);
        
        -- Logic thưởng thêm
        IF @order_total >= 200000 SET @points_earned = @points_earned + 10;
        IF @order_total >= 500000 SET @points_earned = @points_earned + 30;
        
        -- Cộng dồn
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
-- Sửa đổi: JOIN với bảng Product để lấy Base_price
-- =============================================
CREATE OR ALTER FUNCTION dbo.fn_CalculateOrderTotalWithDiscount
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
    
    IF @order_id IS NULL OR @order_id <= 0 RETURN 0;
    
    IF NOT EXISTS (SELECT 1 FROM dbo.[Order] WHERE Order_ID = @order_id) RETURN 0;
    
    -- 3. [SỬA] Tính tổng giá trị đơn hàng bằng cách JOIN với Product
    SELECT @subtotal = SUM(i.Quantity * p.Base_price)
    FROM dbo.Include i
    JOIN dbo.Product p ON i.Product_ID = p.Product_ID
    WHERE i.Order_ID = @order_id;
    
    IF @subtotal IS NULL RETURN 0;
    
    -- 4. Kiểm tra voucher
    SELECT @voucher_id = Voucher_ID
    FROM dbo.[Use]
    WHERE Order_ID = @order_id;
    
    -- 5. Tính giảm giá
    IF @voucher_id IS NOT NULL
    BEGIN
        SELECT 
            @discount_rate = Discount_rate,
            @voucher_valid = CASE 
                WHEN @current_date BETWEEN Validity_Start_date AND Validity_End_date THEN 1
                ELSE 0
            END
        FROM dbo.Voucher
        WHERE Voucher_ID = @voucher_id;
        
        IF @voucher_valid = 1 AND @discount_rate > 0
        BEGIN
            SET @discount_amount = @subtotal * @discount_rate / 100.0;
            
            -- Giới hạn giảm tối đa 50%
            IF @discount_amount > @subtotal * 0.5
            BEGIN
                SET @discount_amount = @subtotal * 0.5;
            END
        END
    END
    
    -- 6. Tính tổng cuối
    SET @final_total = @subtotal - @discount_amount;
    
    IF @final_total < 0 SET @final_total = 0;
    
    RETURN @final_total;
END;
GO