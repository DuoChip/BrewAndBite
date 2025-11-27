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
        THROW 51000, N'customer_id không hợp lệ', 1;

    DECLARE @cart_id INT;

    -- Tìm giỏ hàng "placed" hiện tại
    SELECT TOP 1 @cart_id = order_id
    FROM dbo.[Order]
    WHERE customer_id = @customer_id 
      AND status = 'placed'
      AND total_base_price = 0
    ORDER BY order_id DESC;

    -- Nếu chưa có thì tạo mới
    IF @cart_id IS NULL
    BEGIN
        INSERT INTO dbo.[Order](order_time, customer_id, total_base_price, status)
        VALUES (SYSUTCDATETIME(), @customer_id, 0, 'placed');

        SET @cart_id = SCOPE_IDENTITY();
    END

    -- Trả về danh sách item trong giỏ
    SELECT 
        o.order_id,
        od.product_id,
        od.branch_id,
        CONCAT(o.order_id, '-', od.product_id, '-', od.branch_id) AS item_key,
        p.name,
        p.description,
        od.quantity,
        od.unit_price,
        CAST(od.quantity * od.unit_price AS DECIMAL(18,2)) AS line_total
    FROM dbo.Include od
    JOIN dbo.[Order] o ON od.order_id = o.order_id
    JOIN dbo.Product p ON od.product_id = p.product_id
    WHERE o.order_id = @cart_id
    ORDER BY od.product_id;
END
GO



/*============================================================
  2. sp_Cart_AddItem
============================================================*/
USE BrewAndBite;
GO

ALTER PROCEDURE dbo.sp_Cart_AddItem
(
    @customer_id INT,
    @product_id INT,
    @quantity INT,
    @branch_id INT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @customer_id <= 0 OR @product_id <= 0 OR @quantity <= 0
        THROW 51000, N'Tham số không hợp lệ', 1;

    DECLARE 
        @cart_id INT,
        @unit_price DECIMAL(10,2),
        @target_branch INT = @branch_id;

    -- [SỬA LẠI ĐOẠN NÀY]
    -- Cho phép trạng thái là 'available' HOẶC 'Đang bán' HOẶC 'Available'
    SELECT @unit_price = Base_price
    FROM dbo.Product
    WHERE Product_ID = @product_id 
      AND (Status = 'available' OR Status = N'Đang bán' OR Status = 'Available');

    IF @unit_price IS NULL
        THROW 51001, N'Sản phẩm không tồn tại hoặc đã ngừng kinh doanh', 1;

    -- Nếu không truyền branch -> chọn chi nhánh đầu tiên
    IF @target_branch IS NULL
    BEGIN
        SELECT TOP 1 @target_branch = Branch_ID
        FROM dbo.Branch
        WHERE Status = N'mở cửa' OR Status = 'open' -- Fix thêm chỗ này cho chắc
        ORDER BY Branch_ID;

        IF @target_branch IS NULL
            THROW 51002, N'Không tìm thấy chi nhánh hợp lệ', 1;
    END

    -- Tìm hoặc tạo giỏ hàng (giữ nguyên logic cũ)
    SELECT TOP 1 @cart_id = Order_ID
    FROM dbo.[Order]
    WHERE Customer_ID = @customer_id 
      AND (Status = 'placed' OR Status = N'đã đặt') -- Fix thêm tiếng Việt
      AND Total_base_price = 0
    ORDER BY Order_ID DESC;

    IF @cart_id IS NULL
    BEGIN
        INSERT INTO dbo.[Order](Order_time, Customer_ID, Total_base_price, Status)
        VALUES (SYSUTCDATETIME(), @customer_id, 0, N'đã đặt'); -- Tạo đơn mới trạng thái 'đã đặt'

        SET @cart_id = SCOPE_IDENTITY();
    END

    -- Nếu món đã tồn tại → cập nhật số lượng
    IF EXISTS (
        SELECT 1 
        FROM dbo.Include
        WHERE Order_ID = @cart_id
          AND Product_ID = @product_id
          AND Branch_ID = @target_branch
    )
    BEGIN
        UPDATE dbo.Include
        SET Quantity = Quantity + @quantity
        WHERE Order_ID = @cart_id
          AND Product_ID = @product_id
          AND Branch_ID = @target_branch;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.Include(Order_ID, Product_ID, Branch_ID, Quantity, Unit_price)
        VALUES (@cart_id, @product_id, @target_branch, @quantity, @unit_price);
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

    IF @order_id <= 0 OR @product_id <= 0 OR @branch_id <= 0 OR @quantity < 0
        THROW 51000, N'Tham số không hợp lệ', 1;

    -- Nếu quantity = 0 → xoá item
    IF @quantity = 0
    BEGIN
        DELETE FROM dbo.Include
        WHERE order_id = @order_id
          AND product_id = @product_id
          AND branch_id = @branch_id;

        IF @@ROWCOUNT = 0
            THROW 51003, N'Không tìm thấy sản phẩm trong giỏ hàng', 1;

        RETURN;
    END

    -- Cập nhật số lượng
    UPDATE dbo.Include
    SET quantity = @quantity
    WHERE order_id = @order_id
      AND product_id = @product_id
      AND branch_id = @branch_id;

    IF @@ROWCOUNT = 0
        THROW 51003, N'Không tìm thấy sản phẩm trong giỏ hàng', 1;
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

    IF @order_id <= 0 OR @product_id <= 0 OR @branch_id <= 0
        THROW 51000, N'Tham số không hợp lệ', 1;

    DELETE FROM dbo.Include
    WHERE order_id = @order_id
      AND product_id = @product_id
      AND branch_id = @branch_id;

    IF @@ROWCOUNT = 0
        THROW 51003, N'Không tìm thấy sản phẩm trong giỏ hàng', 1;
END
GO
