-- =============================================
-- File: 06_functions.sql
-- Mô t?: Các hàm tính toán (Ph?n 2.4)
-- Yêu c?u:
-- - Ch?a câu l?nh IF và/ho?c LOOP ?? tính toán
-- - Có s? d?ng con tr? (CURSOR)
-- - Ch?a câu l?nh truy v?n d? li?u
-- - Có tham s? ??u vào và ki?m tra tham s?
-- =============================================

USE BrewAndBite;
GO

-- =============================================
-- HÀM 1: Tính ?i?m tích l?y cho khách hàng d?a trên l?ch s? mua hàng
-- S? d?ng CURSOR, IF, LOOP, truy v?n d? li?u
-- =============================================
IF OBJECT_ID('dbo.fn_CalculateLoyaltyPoints', 'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_CalculateLoyaltyPoints;
GO

CREATE FUNCTION dbo.fn_CalculateLoyaltyPoints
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
    DECLARE @order_id INT;
    
    -- Ki?m tra tham s? ??u vào
    IF @customer_id IS NULL OR @customer_id <= 0
        RETURN 0;
    
    -- M?c ??nh kho?ng th?i gian là 30 ngày g?n nh?t
    IF @start_date IS NULL
        SET @start_date = DATEADD(DAY, -30, GETDATE());
    IF @end_date IS NULL
        SET @end_date = GETDATE();
    
    -- Ki?m tra khách hàng có t?n t?i không
    IF NOT EXISTS (SELECT 1 FROM dbo.Customer WHERE customer_id = @customer_id)
        RETURN 0;
    
    -- Khai báo con tr? ?? duy?t qua các ??n hàng
    DECLARE order_cursor CURSOR FOR
        SELECT 
            o.order_id,
            ISNULL(o.total_base_price, 0) AS order_total
        FROM dbo.Orders o
        WHERE o.customer_id = @customer_id
            AND o.order_time BETWEEN @start_date AND @end_date
            AND o.status = 'completed'
        ORDER BY o.order_time;
    
    OPEN order_cursor;
    FETCH NEXT FROM order_cursor INTO @order_id, @order_total;
    
    -- Duy?t qua t?ng ??n hàng
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Tính ?i?m tích l?y: 1 ?i?m cho m?i 10,000 VN?
        SET @points_earned = CAST(@order_total / 10000.0 AS INT);
        
        -- N?u ??n hàng trên 200,000 VN?, thêm 10 ?i?m th??ng
        IF @order_total >= 200000
        BEGIN
            SET @points_earned = @points_earned + 10;
        END
        
        -- N?u ??n hàng trên 500,000 VN?, thêm 30 ?i?m th??ng
        IF @order_total >= 500000
        BEGIN
            SET @points_earned = @points_earned + 30;
        END
        
        SET @total_points = @total_points + @points_earned;
        
        FETCH NEXT FROM order_cursor INTO @order_id, @order_total;
    END
    
    CLOSE order_cursor;
    DEALLOCATE order_cursor;
    
    RETURN @total_points;
END;
GO

-- =============================================
-- HÀM 2: Tính t?ng giá tr? ??n hàng v?i gi?m giá voucher
-- S? d?ng IF, truy v?n d? li?u, ki?m tra tham s?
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
    
    -- Ki?m tra tham s? ??u vào
    IF @order_id IS NULL OR @order_id <= 0
        RETURN 0;
    
    -- Ki?m tra ??n hàng có t?n t?i không
    IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE order_id = @order_id)
        RETURN 0;
    
    -- Tính t?ng giá tr? ??n hàng t? Order_Detail
    SELECT @subtotal = SUM(quantity * unit_price)
    FROM dbo.Order_Detail
    WHERE order_id = @order_id;
    
    -- N?u không có chi ti?t ??n hàng, tr? v? 0
    IF @subtotal IS NULL
        RETURN 0;
    
    -- Ki?m tra ??n hàng có s? d?ng voucher không
    SELECT @voucher_id = voucher_id
    FROM dbo.UseVoucher
    WHERE order_id = @order_id;
    
    -- N?u có voucher, ki?m tra tính h?p l?
    IF @voucher_id IS NOT NULL
    BEGIN
        SELECT 
            @discount_rate = discount_rate,
            @voucher_valid = CASE 
                WHEN @current_date BETWEEN validity_start AND validity_end THEN 1
                ELSE 0
            END
        FROM dbo.Voucher
        WHERE voucher_id = @voucher_id;
        
        -- N?u voucher h?p l?, tính s? ti?n gi?m giá
        IF @voucher_valid = 1 AND @discount_rate > 0
        BEGIN
            SET @discount_amount = @subtotal * @discount_rate / 100.0;
            
            -- Gi?i h?n s? ti?n gi?m t?i ?a là 50% giá tr? ??n hàng
            IF @discount_amount > @subtotal * 0.5
            BEGIN
                SET @discount_amount = @subtotal * 0.5;
            END
        END
    END
    
    -- Tính t?ng cu?i cùng
    SET @final_total = @subtotal - @discount_amount;
    
    -- ??m b?o t?ng không âm
    IF @final_total < 0
        SET @final_total = 0;
    
    RETURN @final_total;
END;
GO

-- =============================================
-- VÍ D? S? D?NG
-- =============================================
/*
-- Test hàm 1: Tính ?i?m tích l?y cho khách hàng
SELECT dbo.fn_CalculateLoyaltyPoints(1, NULL, NULL) AS total_points;

-- Test hàm 1: Tính ?i?m tích l?y trong kho?ng th?i gian
SELECT dbo.fn_CalculateLoyaltyPoints(1, '2024-01-01', '2024-12-31') AS total_points;

-- Test hàm 1: V?i customer_id không h?p l?
SELECT dbo.fn_CalculateLoyaltyPoints(-1, NULL, NULL) AS total_points;

-- Test hàm 2: Tính t?ng ??n hàng v?i gi?m giá
SELECT dbo.fn_CalculateOrderTotalWithDiscount(9000) AS final_total;

-- Test hàm 2: V?i order_id không t?n t?i
SELECT dbo.fn_CalculateOrderTotalWithDiscount(99999) AS final_total;

-- S? d?ng hàm trong truy v?n
SELECT 
    o.order_id,
    o.order_time,
    o.total_base_price AS original_total,
    dbo.fn_CalculateOrderTotalWithDiscount(o.order_id) AS discounted_total
FROM dbo.Orders o
WHERE o.status = 'completed';
*/

