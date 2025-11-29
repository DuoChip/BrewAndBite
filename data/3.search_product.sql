USE BrewAndBite;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SearchProducts
    @product_name NVARCHAR(150) = NULL,
    @status NVARCHAR(20) = NULL,
    @min_price DECIMAL(10, 2) = NULL,
    @max_price DECIMAL(10, 2) = NULL,
    @branch_id INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        p.Product_ID,
        p.Name AS Product_Name,
        p.Description,
        p.Base_price,
        p.Status,
        
        -- [SỬA ĐOẠN NÀY]
        -- Nếu chọn chi nhánh -> Lấy số lượng chi nhánh đó
        -- Nếu KHÔNG chọn chi nhánh -> Tính TỔNG số lượng đang có ở tất cả chi nhánh
        CASE 
            WHEN @branch_id IS NOT NULL THEN 
                (SELECT o.Stock_Quantity 
                 FROM dbo.Offer o 
                 WHERE o.Product_ID = p.Product_ID 
                   AND o.Branch_ID = @branch_id)
            ELSE 
                (SELECT SUM(o.Stock_Quantity) 
                 FROM dbo.Offer o 
                 WHERE o.Product_ID = p.Product_ID)
        END AS Stock_Quantity

    FROM dbo.Product p
    WHERE 
        1 = 1
        AND (@product_name IS NULL OR p.Name LIKE N'%' + @product_name + N'%')
        AND (@status IS NULL OR p.Status = @status)
        AND (@min_price IS NULL OR p.Base_price >= @min_price)
        AND (@max_price IS NULL OR p.Base_price <= @max_price)
        AND (
            @branch_id IS NULL 
            OR EXISTS (
                SELECT 1 
                FROM dbo.Offer o
                WHERE o.Product_ID = p.Product_ID
                  AND o.Branch_ID = @branch_id
            )
        )
    ORDER BY p.Product_ID DESC;
END;
GO