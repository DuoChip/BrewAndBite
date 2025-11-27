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
    @branch_list NVARCHAR(MAX) = 'ALL'
AS
BEGIN
    SET NOCOUNT ON;
    
    IF @name IS NULL OR LTRIM(RTRIM(@name)) = '' 
        THROW 51000, 'Name required.', 1;

    IF @base_price < 0 
        THROW 51003, 'Price must be >= 0.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Product WHERE Name = @name)
        THROW 51006, 'Duplicate name.', 1;

    INSERT INTO dbo.Product (Name, Description, Base_price, Status, Last_modified_by)
    VALUES (@name, @description, @base_price, @status, @user_id);

    DECLARE @new_id INT = SCOPE_IDENTITY();

    IF @branch_list = 'ALL' OR @branch_list IS NULL
    BEGIN
        INSERT INTO dbo.Offer (Product_ID, Branch_ID, Stock_Quantity)
        SELECT @new_id, Branch_ID, 100
        FROM dbo.Branch
        WHERE Status = N'mở cửa';
    END
    ELSE
    BEGIN
        INSERT INTO dbo.Offer (Product_ID, Branch_ID, Stock_Quantity)
        SELECT @new_id, CAST(value AS INT), 100
        FROM STRING_SPLIT(@branch_list, ',')
        WHERE CAST(value AS INT) IN 
              (SELECT Branch_ID FROM dbo.Branch WHERE Status = N'mở cửa');
    END

    SELECT @new_id AS new_product_id;
END;
GO


-- =============================================
-- 2. sp_Update_Product
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_Update_Product
    @product_id INT,
    @name NVARCHAR(150) = NULL,
    @description NVARCHAR(MAX) = NULL,
    @base_price DECIMAL(10,2) = NULL,
    @status NVARCHAR(20) = NULL,
    @user_id INT,
    @branch_list NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Product WHERE Product_ID = @product_id)
        THROW 51010, 'Product not found.', 1;

    UPDATE dbo.Product
    SET
        Name = COALESCE(@name, Name),
        Description = COALESCE(@description, Description),
        Base_price = COALESCE(@base_price, Base_price),
        Status = COALESCE(@status, Status),
        Last_modified_by = @user_id
    WHERE Product_ID = @product_id;

    IF @branch_list IS NOT NULL
    BEGIN
        DECLARE @Target TABLE (BID INT);

        IF @branch_list = 'ALL'
        BEGIN
            INSERT INTO @Target 
            SELECT Branch_ID FROM dbo.Offer WHERE Product_ID = @product_id;
        END
        ELSE 
        BEGIN
            INSERT INTO @Target 
            SELECT CAST(value AS INT) FROM STRING_SPLIT(@branch_list, ',');
        END

        INSERT INTO dbo.Offer (Product_ID, Branch_ID, Stock_Quantity)
        SELECT @product_id, t.BID, 100
        FROM @Target t
        WHERE NOT EXISTS 
          (SELECT 1 FROM dbo.Offer o 
           WHERE o.Product_ID=@product_id AND o.Branch_ID=t.BID);

        DELETE o
        FROM dbo.Offer o
        WHERE o.Product_ID = @product_id
          AND o.Branch_ID NOT IN (SELECT BID FROM @Target)
          AND NOT EXISTS (
              SELECT 1 FROM dbo.Include i 
              WHERE i.Product_ID=o.Product_ID AND i.Branch_ID=o.Branch_ID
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
    @branch_list NVARCHAR(MAX) = 'ALL'
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Target TABLE (BID INT);

    IF @branch_list = 'ALL' OR @branch_list IS NULL
        INSERT INTO @Target SELECT Branch_ID FROM dbo.Offer WHERE Product_ID = @product_id;
    ELSE
        INSERT INTO @Target SELECT CAST(value AS INT) FROM STRING_SPLIT(@branch_list, ',');

    IF EXISTS (
        SELECT 1 
        FROM dbo.Include i
        JOIN @Target t ON i.Branch_ID = t.BID
        WHERE i.Product_ID = @product_id
    )
        THROW 51022, 'Cannot delete: Product exists in orders.', 1;

    DELETE o
    FROM dbo.Offer o
    JOIN @Target t ON o.Branch_ID = t.BID
    WHERE o.Product_ID = @product_id;

    IF @branch_list = 'ALL' 
       OR NOT EXISTS (SELECT 1 FROM dbo.Offer WHERE Product_ID = @product_id)
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.Review WHERE Product_ID = @product_id)
            THROW 51023, 'Cannot delete: Product has reviews.', 1;

        DELETE FROM dbo.Product WHERE Product_ID = @product_id;
    END
END;
GO
