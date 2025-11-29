USE BrewAndBite;
GO

-- =============================================
-- 1. sp_Add_Product
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_Add_Product
    @name NVARCHAR(150),
    @description NVARCHAR(MAX) = NULL,
    @base_price DECIMAL(10,2),
    @status NVARCHAR(20) = N'Đang bán',
    @user_id INT, 
    @branch_list NVARCHAR(MAX) = 'ALL',
    @stock INT = 100
AS
BEGIN
    SET NOCOUNT ON;
    
    EXEC sp_set_session_context 'user_id', @user_id;

    IF @name IS NULL OR LTRIM(RTRIM(@name)) = '' 
        THROW 51000, 'Name required.', 1;

    IF @base_price < 0 
        THROW 51003, 'Price must be >= 0.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Product WHERE Name = @name)
        THROW 51006, 'Duplicate name.', 1;

    INSERT INTO dbo.Product (Name, Description, Base_price, Status)
    VALUES (@name, @description, @base_price, @status);

    DECLARE @new_id INT = SCOPE_IDENTITY();

    IF @branch_list = 'ALL' OR @branch_list IS NULL
    BEGIN
        INSERT INTO dbo.Offer (Product_ID, Branch_ID, Stock_Quantity)
        SELECT @new_id, Branch_ID, @stock
        FROM dbo.Branch
        WHERE Status = N'mở cửa';
    END
    ELSE
    BEGIN
        INSERT INTO dbo.Offer (Product_ID, Branch_ID, Stock_Quantity)
        SELECT @new_id, CAST(value AS INT), @stock
        FROM STRING_SPLIT(@branch_list, ',')
        WHERE CAST(value AS INT) IN 
              (SELECT Branch_ID FROM dbo.Branch);
    END

    SELECT @new_id AS new_product_id;
END;
GO


-- =============================================
-- 2. sp_Update_Product
-- [ĐÃ SỬA LỖI CÚ PHÁP IF/ELSE]
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_Update_Product
    @product_id INT,
    @name NVARCHAR(150) = NULL,
    @description NVARCHAR(MAX) = NULL,
    @base_price DECIMAL(10,2) = NULL,
    @status NVARCHAR(20) = NULL,
    @user_id INT,
    @branch_list NVARCHAR(MAX) = NULL,
    @stock INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Lấy ID người dùng hiện tại (cho Trigger kiểm tra quyền)
    EXEC sp_set_session_context 'user_id', @user_id;

    IF NOT EXISTS (SELECT 1 FROM dbo.Product WHERE Product_ID = @product_id)
        THROW 51010, 'Product not found.', 1;

    -- 1. Cập nhật thông tin cơ bản
    UPDATE dbo.Product
    SET
        Name = COALESCE(@name, Name),
        Description = COALESCE(@description, Description),
        Base_price = COALESCE(@base_price, Base_price),
        Status = COALESCE(@status, Status)
    WHERE Product_ID = @product_id;

    -- 2. Xử lý phân phối chi nhánh và kho
    IF @branch_list IS NOT NULL
    BEGIN
        DECLARE @Target TABLE (BID INT);

        -- [FIX QUAN TRỌNG]: Khi chọn ALL, lấy TOÀN BỘ chi nhánh, không lọc Status.
        -- Điều này đảm bảo Update chạy đúng ngay cả khi chi nhánh bị đổi trạng thái hoặc sai chính tả.
        IF @branch_list = 'ALL'
        BEGIN
            INSERT INTO @Target 
            SELECT Branch_ID FROM dbo.Branch; 
        END
        ELSE 
        BEGIN
            INSERT INTO @Target 
            SELECT CAST(value AS INT) FROM STRING_SPLIT(@branch_list, ',');
        END

        -- Logic cập nhật kho
        IF @stock IS NOT NULL
        BEGIN
            -- A1. Cập nhật số lượng cho những chi nhánh ĐÃ CÓ trong bảng Offer
            UPDATE o
            SET Stock_Quantity = @stock
            FROM dbo.Offer o
            JOIN @Target t ON o.Branch_ID = t.BID
            WHERE o.Product_ID = @product_id;

            -- A2. Thêm mới vào kho nếu chưa có
            INSERT INTO dbo.Offer (Product_ID, Branch_ID, Stock_Quantity)
            SELECT @product_id, t.BID, @stock
            FROM @Target t
            WHERE NOT EXISTS (
                SELECT 1 FROM dbo.Offer o 
                WHERE o.Product_ID = @product_id AND o.Branch_ID = t.BID
            );
        END
        ELSE
        BEGIN
            -- B. Nếu không nhập Stock (@stock là NULL):
            -- Chỉ thêm mới (mặc định 0) cho chi nhánh chưa có. KHÔNG UPDATE cái cũ để tránh mất dữ liệu.
            INSERT INTO dbo.Offer (Product_ID, Branch_ID, Stock_Quantity)
            SELECT @product_id, t.BID, 0
            FROM @Target t
            WHERE NOT EXISTS (
                SELECT 1 FROM dbo.Offer o 
                WHERE o.Product_ID = @product_id AND o.Branch_ID = t.BID
            );
        END

        -- Xóa sản phẩm khỏi các chi nhánh không được chọn (Cleanup)
        -- Chỉ xóa nếu chưa có đơn hàng liên quan
        DELETE o
        FROM dbo.Offer o
        WHERE o.Product_ID = @product_id
          AND o.Branch_ID NOT IN (SELECT BID FROM @Target)
          AND NOT EXISTS (
              SELECT 1 
              FROM dbo.Include i
              JOIN dbo.[Order] ord ON i.Order_ID = ord.Order_ID
              WHERE i.Product_ID = o.Product_ID 
                AND ord.Branch_ID = o.Branch_ID
          );
    END

    SELECT 'Update success' AS message;
END;
GO



-- =============================================
-- 3. sp_Delete_Product
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_Delete_Product
    @product_id INT,
    @user_id INT,
    @branch_list NVARCHAR(MAX) = 'ALL'
AS
BEGIN
    SET NOCOUNT ON;

    EXEC sp_set_session_context 'user_id', @user_id;

    DECLARE @Target TABLE (BID INT);

    IF @branch_list = 'ALL' OR @branch_list IS NULL
        INSERT INTO @Target SELECT Branch_ID FROM dbo.Offer WHERE Product_ID = @product_id;
    ELSE
        INSERT INTO @Target SELECT CAST(value AS INT) FROM STRING_SPLIT(@branch_list, ',');

    -- Kiểm tra ràng buộc toàn vẹn
    IF EXISTS (
        SELECT 1 
        FROM dbo.Include i
        JOIN dbo.[Order] ord ON i.Order_ID = ord.Order_ID
        JOIN @Target t ON ord.Branch_ID = t.BID
        WHERE i.Product_ID = @product_id
    )
        THROW 51022, 'Cannot delete: Product exists in orders.', 1;

    -- Xóa trong bảng Offer trước
    DELETE o
    FROM dbo.Offer o
    JOIN @Target t ON o.Branch_ID = t.BID
    WHERE o.Product_ID = @product_id;

    -- Nếu xóa khỏi tất cả chi nhánh thì xóa luôn sản phẩm
    IF @branch_list = 'ALL' 
       OR NOT EXISTS (SELECT 1 FROM dbo.Offer WHERE Product_ID = @product_id)
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.Review WHERE Product_ID = @product_id)
            THROW 51023, 'Cannot delete: Product has reviews.', 1;

        DELETE FROM dbo.Product WHERE Product_ID = @product_id;
    END
END;
GO