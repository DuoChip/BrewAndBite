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
CREATE OR ALTER PROCEDURE dbo.sp_Checkout_Order
    @order_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON; -- Tự động Rollback nếu có lỗi bất kỳ

    BEGIN TRANSACTION;

    BEGIN TRY
        -- 1. Kiểm tra đơn hàng tồn tại và đang trong giỏ
        -- Đồng thời lấy luôn Branch_ID và Customer_ID để dùng bên dưới
        DECLARE @branch_id INT;
        DECLARE @customer_id INT;

        SELECT @branch_id = Branch_ID, @customer_id = Place_Customer_ID
        FROM dbo.[Order]
        WHERE Order_ID = @order_id AND Status = N'trong giỏ';

        IF @branch_id IS NULL
        BEGIN
            THROW 51009, N'Đơn hàng không tồn tại hoặc đã được đặt trước đó.', 1;
        END

        -- =================================================================
        -- [MỚI] 1.5. KIỂM TRA VÀ TRỪ TỒN KHO (Logic bổ sung)
        -- =================================================================
        
        -- A. Kiểm tra xem có món nào mua quá số lượng tồn kho không
        DECLARE @OutOfStockProduct NVARCHAR(150);

        SELECT TOP 1 @OutOfStockProduct = p.Name
        FROM dbo.Include i
        JOIN dbo.Product p ON i.Product_ID = p.Product_ID
        JOIN dbo.Offer o ON i.Product_ID = o.Product_ID AND o.Branch_ID = @branch_id
        WHERE i.Order_ID = @order_id
          AND i.Quantity > o.Stock_Quantity;

        IF @OutOfStockProduct IS NOT NULL
        BEGIN
            DECLARE @ErrMsg NVARCHAR(200) = N'Lỗi: Sản phẩm "' + @OutOfStockProduct + N'" không đủ hàng trong kho.';
            THROW 51002, @ErrMsg, 1;
        END

        -- B. Thực hiện trừ tồn kho trong bảng Offer
        UPDATE o
        SET o.Stock_Quantity = o.Stock_Quantity - i.Quantity
        FROM dbo.Offer o
        JOIN dbo.Include i ON o.Product_ID = i.Product_ID
        WHERE i.Order_ID = @order_id
          AND o.Branch_ID = @branch_id;

        -- =================================================================
        -- 2. CẬP NHẬT TRẠNG THÁI ĐƠN HÀNG (Logic cũ của bạn)
        -- =================================================================
        UPDATE dbo.[Order]
        SET Status = N'đã đặt', 
            Order_time = GETDATE()
        WHERE Order_ID = @order_id;

        -- =================================================================
        -- 3. TÍNH VÀ CẬP NHẬT ĐIỂM LOYALTY (Logic cũ của bạn)
        -- =================================================================
        DECLARE @loyalty_points INT;

        -- Lưu ý: Hàm này cần đảm bảo tồn tại và nhận 3 tham số như bạn viết
        -- Nếu hàm của bạn chỉ có 1 tham số, hãy sửa dòng dưới thành: dbo.fn_CalculateLoyaltyPoints(@customer_id)
        SET @loyalty_points = dbo.fn_CalculateLoyaltyPoints(@customer_id, NULL, NULL);

        UPDATE dbo.Customer
        SET Loyalty_points = @loyalty_points
        WHERE Customer_ID = @customer_id;

        -- Commit giao dịch nếu tất cả thành công
        COMMIT TRANSACTION;

        -- 4. TRẢ VỀ THÔNG BÁO
        SELECT N'Đặt hàng thành công!' AS Message;

    END TRY
    BEGIN CATCH
        -- Nếu có lỗi, hoàn tác mọi thay đổi (không trừ kho, không update đơn)
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        
        -- Ném lỗi ra cho Backend
        DECLARE @ErrorMsg NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR(@ErrorMsg, 16, 1);
    END CATCH
END;
GO