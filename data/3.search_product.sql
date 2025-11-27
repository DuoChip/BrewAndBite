USE BrewAndBite;
GO

-- =============================================
-- Author: Nhóm 2
-- Name: sp_SearchProducts (Yêu cầu 2.3)
-- Description: Tìm kiếm sản phẩm theo tên, giá, trạng thái
-- =============================================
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
        p.product_id,
        p.name AS product_name, -- Alias cho khớp với frontend
        p.name,                 -- Giữ cột gốc
        p.description,
        p.base_price,
        p.status,
        p.last_modified_by,
        -- Lấy thêm tên category nếu cần hiển thị
        c.name AS category_name
    FROM dbo.Product p
    -- LEFT JOIN với Category nếu bạn muốn hiển thị tên nhóm (Optional)
    -- Giả sử có bảng Category nhưng chưa có FK trực tiếp trong Product, 
    -- hoặc nếu bạn muốn join qua bảng trung gian (nếu có). 
    -- Ở đây tôi để đơn giản theo bảng Product gốc.
    LEFT JOIN dbo.Category c ON 1=0 -- Placeholder nếu chưa có liên kết
    WHERE 1=1
    -- 1. Tìm theo tên (gần đúng)
    AND (@product_name IS NULL OR p.name LIKE N'%' + @product_name + N'%')
    
    -- 2. Lọc theo trạng thái (nếu có)
    AND (@status IS NULL OR p.status = @status)
    
    -- 3. Lọc theo khoảng giá
    AND (@min_price IS NULL OR p.base_price >= @min_price)
    AND (@max_price IS NULL OR p.base_price <= @max_price)
    
    -- 4. Lọc theo chi nhánh (Kiểm tra xem sản phẩm có trong Offer của chi nhánh đó không)
    AND (@branch_id IS NULL OR EXISTS (
        SELECT 1 FROM dbo.Offer o 
        WHERE o.product_id = p.product_id AND o.branch_id = @branch_id
    ))
    
    ORDER BY p.product_id DESC; -- Sản phẩm mới nhất lên đầu
END;
GO