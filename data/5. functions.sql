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
    
    -- Mặc định khoảng thời gian nếu để NULL (Lấy từ năm 2000 đến tương lai xa)
    IF @start_date IS NULL SET @start_date = '2000-01-01';
    IF @end_date IS NULL SET @end_date = '2099-12-31';

    -- Tính toán dựa trên SET-BASED (Nhanh hơn dùng CURSOR)
    SELECT @total_points = SUM(OrderPoints)
    FROM (
        SELECT 
            -- 1. Tính tổng tiền hàng TRƯỚC VOUCHER (Quantity * Base_price)
            -- 2. Chia 10000 và LÀM TRÒN XUỐNG (FLOOR)
            CAST(FLOOR(SUM(i.Quantity * p.Base_price) / 10000) AS INT) 
            + 
            -- 3. Cộng điểm thưởng Bonus (nếu có logic thưởng thêm)
            -- Ví dụ: Đơn > 500k tặng thêm 30 điểm, > 200k tặng thêm 10 điểm
            CASE 
                WHEN SUM(i.Quantity * p.Base_price) >= 500000 THEN 30
                WHEN SUM(i.Quantity * p.Base_price) >= 200000 THEN 10
                ELSE 0 
            END AS OrderPoints

        FROM dbo.[Order] o
        JOIN dbo.Include i ON o.Order_ID = i.Order_ID
        JOIN dbo.Product p ON i.Product_ID = p.Product_ID
        WHERE o.Place_Customer_ID = @customer_id
          AND o.Status IN (N'đã đặt', 'completed') -- Chỉ tính đơn đã chốt
          AND o.Order_time BETWEEN @start_date AND @end_date
        GROUP BY o.Order_ID
    ) AS CalculatedPoints;

    RETURN ISNULL(@total_points, 0);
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