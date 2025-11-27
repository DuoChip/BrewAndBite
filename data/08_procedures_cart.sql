USE BrewAndBite;
GO

-- =============================================
-- 1. sp_Cart_GetItems
-- =============================================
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
        THROW 51000, 'customer_id không hợp lệ', 1;

    DECLARE @cart_id INT;

    -- Tìm giỏ hàng 'placed' hiện tại
    SELECT TOP 1 @cart_id = order_id
    FROM dbo.Orders
    WHERE customer_id = @customer_id AND status = 'placed' AND total_base_price = 0
    ORDER BY order_id DESC;

    -- Nếu chưa có thì tạo mới
    IF @cart_id IS NULL
    BEGIN
        INSERT INTO dbo.Orders(order_time, customer_id, total_base_price, status)
        VALUES (SYSUTCDATETIME(), @customer_id, 0, 'placed');
        SET @cart_id = SCOPE_IDENTITY();
    END

    -- Trả về chi tiết giỏ hàng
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
    FROM dbo.Order_Detail od
    JOIN dbo.Orders o ON od.order_id = o.order_id
    JOIN dbo.Product p ON od.product_id = p.product_id
    WHERE o.order_id = @cart_id
    ORDER BY od.product_id;
END
GO

-- =============================================
-- 2. sp_Cart_AddItem
-- =============================================
IF OBJECT_ID('dbo.sp_Cart_AddItem', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_Cart_AddItem;
GO

CREATE PROCEDURE dbo.sp_Cart_AddItem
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
        THROW 51000, 'Tham số không hợp lệ', 1;

    DECLARE @cart_id INT, @unit_price DECIMAL(10,2), @target_branch INT = @branch_id;

    -- Lấy giá sản phẩm
    SELECT @unit_price = base_price FROM dbo.Product WHERE product_id = @product_id AND status = 'available';
    IF @unit_price IS NULL
        THROW 51001, 'Sản phẩm không tồn tại hoặc đã ngừng kinh doanh', 1;

    -- Chọn chi nhánh mặc định nếu không truyền
    IF @target_branch IS NULL
    BEGIN
        SELECT TOP 1 @target_branch = branch_id FROM dbo.Branch ORDER BY branch_id;
        IF @target_branch IS NULL
            THROW 51002, 'Không tìm thấy chi nhánh hợp lệ', 1;
    END

    -- Tìm hoặc tạo giỏ hàng
    SELECT TOP 1 @cart_id = order_id
    FROM dbo.Orders
    WHERE customer_id = @customer_id AND status = 'placed' AND total_base_price = 0
    ORDER BY order_id DESC;

    IF @cart_id IS NULL
    BEGIN
        INSERT INTO dbo.Orders(order_time, customer_id, total_base_price, status)
        VALUES (SYSUTCDATETIME(), @customer_id, 0, 'placed');
        SET @cart_id = SCOPE_IDENTITY();
    END

    -- Thêm hoặc cập nhật sản phẩm trong giỏ
    IF EXISTS (
        SELECT 1 FROM dbo.Order_Detail
        WHERE order_id = @cart_id AND product_id = @product_id AND branch_id = @target_branch
    )
    BEGIN
        UPDATE dbo.Order_Detail
        SET quantity = quantity + @quantity
        WHERE order_id = @cart_id AND product_id = @product_id AND branch_id = @target_branch;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.Order_Detail(order_id, product_id, branch_id, quantity, unit_price)
        VALUES (@cart_id, @product_id, @target_branch, @quantity, @unit_price);
    END
END
GO

-- =============================================
-- 3. sp_Cart_UpdateItem
-- =============================================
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
        THROW 51000, 'Tham số không hợp lệ', 1;

    IF @quantity = 0
    BEGIN
        DELETE FROM dbo.Order_Detail 
        WHERE order_id = @order_id AND product_id = @product_id AND branch_id = @branch_id;
        IF @@ROWCOUNT = 0
            THROW 51003, 'Không tìm thấy item trong giỏ', 1;
        RETURN;
    END

    UPDATE dbo.Order_Detail
    SET quantity = @quantity
    WHERE order_id = @order_id AND product_id = @product_id AND branch_id = @branch_id;

    IF @@ROWCOUNT = 0
        THROW 51003, 'Không tìm thấy item trong giỏ', 1;
END
GO

-- =============================================
-- 4. sp_Cart_RemoveItem
-- =============================================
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
        THROW 51000, 'Tham số không hợp lệ', 1;

    DELETE FROM dbo.Order_Detail 
    WHERE order_id = @order_id AND product_id = @product_id AND branch_id = @branch_id;

    IF @@ROWCOUNT = 0
        THROW 51003, 'Không tìm thấy item trong giỏ', 1;
END
GO