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
    
    -- Mặc định thời gian
    IF @start_date IS NULL SET @start_date = '2000-01-01';
    IF @end_date IS NULL SET @end_date = '2099-12-31';

    -- 1. Biến dùng trong Cursor
    DECLARE @CurrentOrderID INT;
    DECLARE @OrderTotalMoney DECIMAL(18,2);
    DECLARE @OrderPoints INT;

    -- 2. Khai báo CURSOR: Chỉ lấy danh sách Order_ID thỏa mãn
    DECLARE OrderCursor CURSOR FOR
        SELECT o.Order_ID
        FROM dbo.[Order] o
        WHERE o.Place_Customer_ID = @customer_id
          AND o.Status IN (N'đã đặt', 'completed')
          AND o.Order_time BETWEEN @start_date AND @end_date;

    -- 3. Mở Cursor
    OPEN OrderCursor;
    FETCH NEXT FROM OrderCursor INTO @CurrentOrderID;

    -- 4. Vòng lặp duyệt từng đơn hàng
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- A. Tính tổng tiền của đơn hàng hiện tại (Truy vấn dữ liệu để tính toán)
        SELECT @OrderTotalMoney = SUM(i.Quantity * p.Base_price)
        FROM dbo.Include i
        JOIN dbo.Product p ON i.Product_ID = p.Product_ID
        WHERE i.Order_ID = @CurrentOrderID;

        -- B. Tính điểm cơ bản (Chia 10000)
        -- ISNULL để phòng trường hợp đơn lỗi không có món
        SET @OrderPoints = CAST(FLOOR(ISNULL(@OrderTotalMoney, 0) / 10000) AS INT);

        -- C. Dùng IF để tính điểm thưởng (Bonus)
        IF @OrderTotalMoney >= 500000
        BEGIN
            SET @OrderPoints = @OrderPoints + 30;
        END
        ELSE IF @OrderTotalMoney >= 200000 -- Sửa lại logic else if cho đúng chuẩn
        BEGIN
            SET @OrderPoints = @OrderPoints + 10; -- Khớp với hàm cũ là 10
        END

        -- D. Cộng dồn vào tổng điểm tích lũy
        SET @total_points = @total_points + @OrderPoints;

        -- Tiếp tục đơn tiếp theo
        FETCH NEXT FROM OrderCursor INTO @CurrentOrderID;
    END

    -- 5. Đóng Cursor
    CLOSE OrderCursor;
    DEALLOCATE OrderCursor;

    RETURN @total_points;
END;
GO


-- =============================================
-- HÀM 2. fn_Count_Products_By_Category(CategoryID)
-- Truy vấn để trả về tổng sản phầm thông qua ID
-- =============================================
CREATE OR ALTER FUNCTION dbo.fn_Count_Products_Cursor
(
    @CategoryKeyword NVARCHAR(50) -- Ví dụ: 'Cà phê', 'Trà', hoặc 'ALL'
)
RETURNS INT
AS
BEGIN
    -- 1. Kiểm tra tham số đầu vào (Validation)
    IF @CategoryKeyword IS NULL
    BEGIN
        RETURN 0;
    END

    DECLARE @TotalCount INT = 0;
    DECLARE @TempProductID INT;

    -- 2. Khai báo Con trỏ (CURSOR)
    -- Lấy danh sách ID sản phẩm thỏa điều kiện
    DECLARE product_cursor CURSOR FOR 
        SELECT p.Product_ID
        FROM dbo.Product p
        LEFT JOIN dbo.Belong_to bt ON p.Product_ID = bt.Product_ID
        LEFT JOIN dbo.Category c ON bt.Category_ID = c.Category_ID
        WHERE 
            p.Status <> N'Ngừng kinh doanh' -- Chỉ đếm món đang bán/hết hàng
            AND (
                @CategoryKeyword = 'ALL' -- Nếu là ALL thì lấy hết
                OR 
                c.Name = @CategoryKeyword  -- Nếu có tên thì lọc theo tên
            );

    -- 3. Mở con trỏ
    OPEN product_cursor;

    -- Lấy dòng đầu tiên
    FETCH NEXT FROM product_cursor INTO @TempProductID;

    -- 4. Vòng lặp (LOOP) để tính toán
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Tính toán: Cộng dồn biến đếm
        SET @TotalCount = @TotalCount + 1;

        -- Lấy dòng tiếp theo
        FETCH NEXT FROM product_cursor INTO @TempProductID;
    END

    -- Đóng và giải phóng con trỏ
    CLOSE product_cursor;
    DEALLOCATE product_cursor;

    RETURN @TotalCount;
END;
GO

-- =============================================
-- HÀM 3: Tính thực thu của đơn hàng (sau khi trừ Voucher)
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
    
    -- 3. Tính tổng giá trị đơn hàng bằng cách JOIN với Product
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