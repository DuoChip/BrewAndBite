-- =============================================
-- File: 07_procedures_crud_product.sql
-- Mô t?: Stored procedures CRUD cho b?ng Product (Yêu c?u 2.1)
-- Bao g?m: INSERT, UPDATE, DELETE v?i validation ??y ??
-- =============================================

USE BrewAndBite;
GO

-- =============================================
-- 1. SP_Product_Insert - Thêm s?n ph?m m?i
-- =============================================
IF OBJECT_ID('dbo.sp_Product_Insert', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_Product_Insert;
GO

CREATE PROCEDURE dbo.sp_Product_Insert
    @name NVARCHAR(150),
    @description NVARCHAR(MAX) = NULL,
    @base_price DECIMAL(10,2),
    @status NVARCHAR(20) = 'available'
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Validation: Tên không ???c r?ng
    IF @name IS NULL OR LTRIM(RTRIM(@name)) = ''
    BEGIN
        THROW 51000, 'Product insert error: "name" must not be empty or whitespace.', 1;
    END
    
    -- Validation: Tên không ???c quá dài
    IF LEN(@name) > 150
    BEGIN
        THROW 51001, 'Product insert error: "name" must not exceed 150 characters.', 1;
    END
    
    -- Validation: Giá ph?i >= 0
    IF @base_price IS NULL
    BEGIN
        THROW 51002, 'Product insert error: "base_price" must be provided.', 1;
    END
    
    IF @base_price < 0
    BEGIN
        THROW 51003, 'Product insert error: "base_price" must be >= 0.', 1;
    END
    
    -- Validation: Giá ph?i h?p lý (ví d?: không quá 10 tri?u)
    IF @base_price > 10000000
    BEGIN
        THROW 51004, 'Product insert error: "base_price" must not exceed 10,000,000 VND.', 1;
    END
    
    -- Validation: Status h?p l?
    IF @status IS NULL OR @status NOT IN ('available','out_of_stock','discontinued')
    BEGIN
        THROW 51005, 'Product insert error: "status" must be one of (available, out_of_stock, discontinued).', 1;
    END
    
    -- Validation: Tên s?n ph?m không ???c trùng
    IF EXISTS (SELECT 1 FROM dbo.Product p WHERE p.name = @name)
    BEGIN
        THROW 51006, 'Product insert error: a product with the same name already exists.', 1;
    END
    
    -- Insert
    INSERT INTO dbo.Product (name, description, base_price, status)
    VALUES (@name, @description, @base_price, @status);
    
    -- Return new product_id
    SELECT SCOPE_IDENTITY() AS new_product_id;
END;
GO

-- =============================================
-- 2. SP_Product_Update - C?p nh?t s?n ph?m
-- =============================================
IF OBJECT_ID('dbo.sp_Product_Update', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_Product_Update;
GO

CREATE PROCEDURE dbo.sp_Product_Update
    @product_id INT,
    @name NVARCHAR(150) = NULL,
    @description NVARCHAR(MAX) = NULL,
    @base_price DECIMAL(10,2) = NULL,
    @status NVARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Ki?m tra s?n ph?m có t?n t?i không
    IF NOT EXISTS (SELECT 1 FROM dbo.Product WHERE product_id = @product_id)
    BEGIN
        THROW 51010, 'Product update error: product_id does not exist.', 1;
    END
    
    -- Validation: Tên không ???c r?ng (n?u có cung c?p)
    IF @name IS NOT NULL AND LTRIM(RTRIM(@name)) = ''
    BEGIN
        THROW 51011, 'Product update error: "name" when provided must not be empty.', 1;
    END
    
    -- Validation: Tên không ???c quá dài
    IF @name IS NOT NULL AND LEN(@name) > 150
    BEGIN
        THROW 51012, 'Product update error: "name" when provided must not exceed 150 characters.', 1;
    END
    
    -- Validation: Giá >= 0 (n?u có cung c?p)
    IF @base_price IS NOT NULL AND @base_price < 0
    BEGIN
        THROW 51013, 'Product update error: "base_price" when provided must be >= 0.', 1;
    END
    
    -- Validation: Giá ph?i h?p lý
    IF @base_price IS NOT NULL AND @base_price > 10000000
    BEGIN
        THROW 51014, 'Product update error: "base_price" when provided must not exceed 10,000,000 VND.', 1;
    END
    
    -- Validation: Status h?p l? (n?u có cung c?p)
    IF @status IS NOT NULL AND @status NOT IN ('available','out_of_stock','discontinued')
    BEGIN
        THROW 51015, 'Product update error: "status" when provided must be one of (available, out_of_stock, discontinued).', 1;
    END
    
    -- Validation: Tên không trùng v?i s?n ph?m khác
    IF @name IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.Product p WHERE p.name = @name AND p.product_id <> @product_id)
        BEGIN
            THROW 51016, 'Product update error: another product already has this name.', 1;
        END
    END
    
    -- Ki?m tra nghi?p v?: Không cho ??i status sang discontinued n?u s?n ph?m ?ang có trong ??n hàng ch?a hoàn thành
    IF @status = 'discontinued' AND EXISTS (
        SELECT 1 FROM dbo.Order_Detail od
        INNER JOIN dbo.Orders o ON od.order_id = o.order_id
        WHERE od.product_id = @product_id 
        AND o.status IN ('placed', 'confirmed', 'preparing', 'delivering')
    )
    BEGIN
        THROW 51017, 'Product update error: cannot set status to discontinued because product is in pending orders.', 1;
    END
    
    -- Update
    UPDATE dbo.Product
    SET
        name = COALESCE(@name, name),
        description = COALESCE(@description, description),
        base_price = COALESCE(@base_price, base_price),
        status = COALESCE(@status, status)
    WHERE product_id = @product_id;
    
    SELECT @product_id AS updated_product_id;
END;
GO

-- =============================================
-- 3. SP_Product_Delete - Xóa s?n ph?m
-- =============================================
-- M?c ?ích: Xóa s?n ph?m kh?i h? th?ng khi không còn ???c s? d?ng
-- Quy t?c xóa:
--   - CH? ???c xóa khi s?n ph?m KHÔNG có trong b?t k? ??n hàng nào (?ã hoàn thành ho?c ?ang x? lý)
--   - CH? ???c xóa khi s?n ph?m KHÔNG có trong b?t k? ?u ?ãi (Offer) nào ?ang ho?t ??ng
--   - CH? ???c xóa khi s?n ph?m KHÔNG có review nào
--   - N?u s?n ph?m ?ã có l?ch s? ??n hàng, nên ??i status sang 'discontinued' thay vì xóa
-- =============================================
IF OBJECT_ID('dbo.sp_Product_Delete', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_Product_Delete;
GO

CREATE PROCEDURE dbo.sp_Product_Delete
    @product_id INT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Validation: product_id ph?i h?p l?
    IF @product_id IS NULL OR @product_id <= 0
    BEGIN
        THROW 51020, 'Product delete error: "product_id" must be a positive integer.', 1;
    END
    
    -- Ki?m tra s?n ph?m có t?n t?i không
    IF NOT EXISTS (SELECT 1 FROM dbo.Product WHERE product_id = @product_id)
    BEGIN
        THROW 51021, 'Product delete error: product_id does not exist.', 1;
    END
    
    -- Ki?m tra: KHÔNG ???c xóa n?u s?n ph?m ?ang có trong ??n hàng (b?t k? tr?ng thái nào)
    IF EXISTS (
        SELECT 1 FROM dbo.Order_Detail od
        WHERE od.product_id = @product_id
    )
    BEGIN
        DECLARE @order_count INT;
        SELECT @order_count = COUNT(DISTINCT od.order_id)
        FROM dbo.Order_Detail od
        WHERE od.product_id = @product_id;
        
        DECLARE @error_msg1 NVARCHAR(500);
        SET @error_msg1 = 'Product delete error: cannot delete product because it exists in ' + 
                         CAST(@order_count AS NVARCHAR(10)) + 
                         ' order(s). Please set status to "discontinued" instead of deleting.';
        THROW 51022, @error_msg1, 1;
    END
    
    -- Ki?m tra: KHÔNG ???c xóa n?u s?n ph?m ?ang có trong ?u ?ãi (Offer)
    IF EXISTS (
        SELECT 1 FROM dbo.Offer o
        WHERE o.product_id = @product_id
    )
    BEGIN
        DECLARE @offer_count INT;
        SELECT @offer_count = COUNT(*)
        FROM dbo.Offer o
        WHERE o.product_id = @product_id;
        
        DECLARE @error_msg2 NVARCHAR(500);
        SET @error_msg2 = 'Product delete error: cannot delete product because it is associated with ' + 
                         CAST(@offer_count AS NVARCHAR(10)) + 
                         ' active offer(s). Please remove offers first.';
        THROW 51023, @error_msg2, 1;
    END
    
    -- Ki?m tra: KHÔNG ???c xóa n?u s?n ph?m có review
    IF EXISTS (
        SELECT 1 FROM dbo.Review r
        WHERE r.product_id = @product_id
    )
    BEGIN
        DECLARE @review_count INT;
        SELECT @review_count = COUNT(*)
        FROM dbo.Review r
        WHERE r.product_id = @product_id;
        
        DECLARE @error_msg3 NVARCHAR(500);
        SET @error_msg3 = 'Product delete error: cannot delete product because it has ' + 
                         CAST(@review_count AS NVARCHAR(10)) + 
                         ' review(s). Please keep the product for historical data.';
        THROW 51024, @error_msg3, 1;
    END
    
    -- N?u t?t c? ?i?u ki?n ??u th?a mãn, th?c hi?n xóa
    DELETE FROM dbo.Product
    WHERE product_id = @product_id;
    
    -- Ki?m tra xóa thành công
    IF @@ROWCOUNT = 0
    BEGIN
        THROW 51025, 'Product delete error: failed to delete product (unknown error).', 1;
    END
    
    SELECT @product_id AS deleted_product_id;
END;
GO

PRINT '?ã t?o thành công 3 stored procedures: sp_Product_Insert, sp_Product_Update, sp_Product_Delete';
GO

