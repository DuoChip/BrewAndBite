USE BrewAndBite;
GO

/*============================================================
  1. sp_Cart_GetItems
============================================================*/
IF OBJECT_ID('dbo.sp_Cart_GetItems', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_Cart_GetItems;
GO

CREATE PROCEDURE dbo.sp_Cart_GetItems
(
    @customer_id INT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @customer_id IS NULL OR @customer_id <= 0
        THROW 51000, N'Customer_ID không hợp lệ', 1;

    DECLARE @cart_id INT;

    -- Tìm giỏ hàng "đã đặt" hiện tại
    SELECT TOP 1 @cart_id = Order_ID
    FROM dbo.[Order]
    WHERE Place_Customer_ID = @customer_id 
      AND Status = N'trong giỏ'
    ORDER BY Order_ID DESC;

    -- Trả về danh sách item
    SELECT 
        o.Order_ID AS order_id,
        i.Product_ID AS product_id,
        o.Branch_ID AS branch_id,
        CONCAT(o.Order_ID, '-', i.Product_ID, '-', o.Branch_ID) AS item_key,
        p.Name AS name,
        p.Description AS description,
        i.Quantity AS quantity,
        p.Base_price AS unit_price,
        CAST(i.Quantity * p.Base_price AS DECIMAL(18,2)) AS line_total
    FROM dbo.Include i
    JOIN dbo.[Order] o ON i.Order_ID = o.Order_ID
    JOIN dbo.Product p ON i.Product_ID = p.Product_ID
    WHERE o.Order_ID = @cart_id
    ORDER BY i.Product_ID;
END
GO

/*============================================================
  2. sp_Cart_AddItem
============================================================*/
IF OBJECT_ID('dbo.sp_Cart_AddItem', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_Cart_AddItem;
GO

CREATE PROCEDURE dbo.sp_Cart_AddItem
(
    @customer_id INT,
    @product_id INT,
    @quantity INT,
    @branch_id INT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @customer_id <= 0 OR @product_id <= 0 OR @quantity <= 0 OR @branch_id <= 0
        THROW 51000, N'Tham số không hợp lệ. Vui lòng chọn chi nhánh.', 1;

    DECLARE @cart_id INT;
    DECLARE @current_branch_id INT;

    -- 1. Kiểm tra Sản phẩm (tiếng Việt)
    IF NOT EXISTS (
        SELECT 1 FROM dbo.Product 
        WHERE Product_ID = @product_id 
          AND (Status = N'Đang bán' OR Status = 'available')
    )
    BEGIN
        THROW 51001, N'Sản phẩm này hiện không có sẵn hoặc đã ngừng kinh doanh.', 1;
    END

    -- 2. Kiểm tra tồn kho tại Chi nhánh
    IF NOT EXISTS (
        SELECT 1 FROM dbo.Offer
        WHERE Product_ID = @product_id 
          AND Branch_ID = @branch_id
          AND Stock_Quantity >= @quantity
    )
    BEGIN
        THROW 51002, N'Sản phẩm đã hết hàng tại chi nhánh này.', 1;
    END

    -- 3. Tìm giỏ hàng hiện tại
    SELECT TOP 1 
        @cart_id = Order_ID,
        @current_branch_id = Branch_ID
    FROM dbo.[Order]
    WHERE Place_Customer_ID = @customer_id 
      AND Status = N'trong giỏ'
    ORDER BY Order_ID DESC;

    -- 4. Xử lý tạo mới hoặc kiểm tra chi nhánh
    IF @cart_id IS NULL
    BEGIN
        INSERT INTO dbo.[Order](Order_time, Place_Customer_ID, Status, Branch_ID)
        VALUES (SYSUTCDATETIME(), @customer_id, N'trong giỏ', @branch_id);

        SET @cart_id = SCOPE_IDENTITY();
    END
    ELSE
    BEGIN
        IF @current_branch_id IS NOT NULL AND @current_branch_id <> @branch_id
        BEGIN
            THROW 51005, N'Giỏ hàng đang chứa món của chi nhánh khác. Vui lòng thanh toán hoặc xóa giỏ cũ trước.', 1;
        END
        
        IF @current_branch_id IS NULL
        BEGIN
            UPDATE dbo.[Order] SET Branch_ID = @branch_id WHERE Order_ID = @cart_id;
        END
    END

    -- 5. Upsert vào bảng Include
    IF EXISTS (
        SELECT 1 FROM dbo.Include
        WHERE Order_ID = @cart_id AND Product_ID = @product_id
    )
    BEGIN
        UPDATE dbo.Include
        SET Quantity = Quantity + @quantity
        WHERE Order_ID = @cart_id AND Product_ID = @product_id;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.Include(Order_ID, Product_ID, Quantity)
        VALUES (@cart_id, @product_id, @quantity);
    END
END
GO

/*============================================================
  3. sp_Cart_UpdateItem
============================================================*/
IF OBJECT_ID('dbo.sp_Cart_UpdateItem', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_Cart_UpdateItem;
GO

CREATE PROCEDURE dbo.sp_Cart_UpdateItem
(
    @order_id INT,
    @product_id INT,
    @branch_id INT, 
    @quantity INT
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @order_id <= 0 OR @product_id <= 0 OR @quantity < 0
        THROW 51000, N'Tham số không hợp lệ', 1;

    -- Xóa món
    IF @quantity = 0
    BEGIN
        DELETE FROM dbo.Include
        WHERE Order_ID = @order_id AND Product_ID = @product_id;
        
        RETURN;
    END

    -- Cập nhật số lượng
    UPDATE dbo.Include
    SET Quantity = @quantity
    WHERE Order_ID = @order_id AND Product_ID = @product_id;

    IF @@ROWCOUNT = 0
        THROW 51003, N'Không tìm thấy sản phẩm trong giỏ hàng để cập nhật', 1;
END
GO

/*============================================================
  4. sp_Cart_RemoveItem
============================================================*/
IF OBJECT_ID('dbo.sp_Cart_RemoveItem', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_Cart_RemoveItem;
GO

CREATE PROCEDURE dbo.sp_Cart_RemoveItem
(
    @order_id INT,
    @product_id INT,
    @branch_id INT 
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @order_id <= 0 OR @product_id <= 0
        THROW 51000, N'Tham số không hợp lệ', 1;

    DELETE FROM dbo.Include
    WHERE Order_ID = @order_id AND Product_ID = @product_id;

    IF @@ROWCOUNT = 0
        THROW 51003, N'Không tìm thấy sản phẩm trong giỏ hàng để xóa', 1;
END
GO

/*============================================================
  5. sp_Checkout_Order 
  Thủ tục Chốt đơn (Checkout)
  Chuyển trạng thái từ 'trong giỏ' -> 'đã đặt'
============================================================*/
CREATE PROCEDURE dbo.sp_Checkout_Order
    @order_id INT
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Kiểm tra đơn hàng tồn tại và đang trong giỏ
    IF NOT EXISTS (SELECT 1 FROM dbo.[Order] WHERE Order_ID = @order_id AND Status = N'trong giỏ')
    BEGIN
        THROW 51009, N'Đơn hàng không tồn tại hoặc đã được đặt trước đó.', 1;
    END

    -- 2. Lấy Customer_ID từ đơn hàng
    DECLARE @customer_id INT;
    SELECT @customer_id = Place_Customer_ID
    FROM dbo.[Order]
    WHERE Order_ID = @order_id;

    -- 3. Cập nhật trạng thái đơn hàng
    UPDATE dbo.[Order]
    SET Status = N'đã đặt', 
        Order_time = GETDATE()
    WHERE Order_ID = @order_id;

    -- 4. Tính điểm loyalty từ hàm
    DECLARE @loyalty_points INT;

    SELECT @loyalty_points = Loyalty_points
    FROM dbo.Customer
    WHERE Customer_ID = @customer_id;

    -- Tính tổng điểm mới
    SET @loyalty_points = dbo.fn_CalculateLoyaltyPoints(@customer_id,NULL, NULL);

    -- 5. Cập nhật Loyalty_points
    UPDATE dbo.Customer
    SET Loyalty_points = @loyalty_points
    WHERE Customer_ID = @customer_id;

    -- 6. Trả về thông báo
    SELECT 
        N'Đặt hàng thành công!' AS Message;
END;
GO
