USE BrewAndBite;
GO
-- =============================================
-- 1. sp_Add_Product (Thêm sản phẩm)
-- Yêu cầu: Validate tên, giá dương, trạng thái...
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_Add_Product
    @name NVARCHAR(150),
    @description NVARCHAR(MAX) = NULL,
    @base_price DECIMAL(10,2),
    @status NVARCHAR(20) = 'available',
    @user_id INT,                        -- ID người tạo (để lưu log & check quyền)
    @branch_list NVARCHAR(MAX) = 'ALL'   -- Danh sách chi nhánh: 'ALL' hoặc '1,2,3'
AS
BEGIN
    SET NOCOUNT ON;
    
    -- 1. VALIDATION (Kiểm tra dữ liệu đầu vào)
    IF @name IS NULL OR LTRIM(RTRIM(@name)) = ''
        THROW 51000, 'Product insert error: "name" must not be empty.', 1;
    
    IF @base_price < 0
        THROW 51003, 'Product insert error: "base_price" must be >= 0.', 1;
        
    IF EXISTS (SELECT 1 FROM dbo.Product WHERE name = @name)
        THROW 51006, 'Product insert error: Product name already exists.', 1;
    
    -- 2. INSERT VÀO BẢNG PRODUCT
    -- Lưu ý: Cần đảm bảo bảng Product đã có cột last_modified_by
    INSERT INTO dbo.Product (name, description, base_price, status, last_modified_by)
    VALUES (@name, @description, @base_price, @status, @user_id);
    
    -- Lấy ID vừa tạo
    DECLARE @new_product_id INT = SCOPE_IDENTITY();
    
    -- 3. TỰ ĐỘNG THÊM VÀO BẢNG OFFER (KHO HÀNG)
    -- Mặc định số lượng tồn kho ban đầu là 100
    
    IF @branch_list = 'ALL' OR @branch_list IS NULL OR @branch_list = ''
    BEGIN
        -- Trường hợp 1: Thêm vào TẤT CẢ các chi nhánh đang mở cửa ('open')
        INSERT INTO dbo.Offer (product_id, branch_id, stock_quantity)
        SELECT @new_product_id, branch_id, 100
        FROM dbo.Branch
        WHERE status = 'open';
    END
    ELSE
    BEGIN
        -- Trường hợp 2: Chỉ thêm vào các chi nhánh được chọn (VD: '1,2')
        -- Sử dụng hàm STRING_SPLIT (SQL Server 2016+) để tách chuỗi
        INSERT INTO dbo.Offer (product_id, branch_id, stock_quantity)
        SELECT @new_product_id, CAST(value AS INT), 100
        FROM STRING_SPLIT(@branch_list, ',')
        WHERE CAST(value AS INT) IN (SELECT branch_id FROM dbo.Branch WHERE status = 'open');
    END
    
    -- 4. TRẢ VỀ KẾT QUẢ
    SELECT @new_product_id AS new_product_id;
END;
GO

-- =============================================
-- 2. SP_UPDATE_PRODUCT - Cập nhật thông tin & Phân phối chi nhánh
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_Update_Product
    @product_id INT,
    @name NVARCHAR(150) = NULL,
    @description NVARCHAR(MAX) = NULL,
    @base_price DECIMAL(10,2) = NULL,
    @status NVARCHAR(20) = NULL,
    @user_id INT,
    @branch_list NVARCHAR(MAX) = NULL -- 'ALL', '1,2', hoặc NULL (không đổi)
AS
BEGIN
    SET NOCOUNT ON;
    
    -- 1. Validation & Update bảng Product (Giữ nguyên)
    IF NOT EXISTS (SELECT 1 FROM dbo.Product WHERE product_id = @product_id)
        THROW 51010, 'Sản phẩm không tồn tại.', 1;

    UPDATE dbo.Product
    SET
        name = COALESCE(@name, name),
        description = COALESCE(@description, description),
        base_price = COALESCE(@base_price, base_price),
        status = COALESCE(@status, status),
        last_modified_by = @user_id
    WHERE product_id = @product_id;

    -- 2. Xử lý cập nhật Chi nhánh (Offer)
    -- Logic: "Sync" - Chi nhánh nào có trong list thì giữ/thêm, không có thì xóa.
    IF @branch_list IS NOT NULL
    BEGIN
        DECLARE @TargetBranches TABLE (branch_id INT);

        -- A. Xác định danh sách chi nhánh đích
        IF @branch_list = 'ALL'
        BEGIN
            INSERT INTO @TargetBranches (branch_id)
            SELECT branch_id FROM dbo.Branch WHERE status = 'open';
        END
        ELSE
        BEGIN
            INSERT INTO @TargetBranches (branch_id)
            SELECT CAST(value AS INT) FROM STRING_SPLIT(@branch_list, ',');
        END

        -- B. Thêm mới (Insert) nếu chưa có
        INSERT INTO dbo.Offer (product_id, branch_id, stock_quantity)
        SELECT @product_id, t.branch_id, 100
        FROM @TargetBranches t
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Offer o 
            WHERE o.product_id = @product_id AND o.branch_id = t.branch_id
        );

        -- C. Xóa (Delete) nếu bị bỏ chọn (Chỉ xóa nếu chưa có đơn hàng)
        -- Lưu ý: Nếu đã có đơn hàng tại chi nhánh đó, ta không xóa mà chỉ cảnh báo hoặc bỏ qua.
        -- Ở đây ta chọn cách "an toàn": Chỉ xóa những Offer chưa từng được mua.
        DELETE o
        FROM dbo.Offer o
        WHERE o.product_id = @product_id
          AND o.branch_id NOT IN (SELECT branch_id FROM @TargetBranches)
          AND NOT EXISTS (
              SELECT 1 FROM dbo.Order_Detail od 
              WHERE od.product_id = o.product_id AND od.branch_id = o.branch_id
          );
    END
    
    SELECT N'Cập nhật thành công' AS message;
END;
GO

-- =============================================
-- 3. SP_Delete_Product - Xóa mềm dẻo (Cụ thể hoặc Tất cả)
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_Delete_Product
    @product_id INT,
    @branch_list NVARCHAR(MAX) = 'ALL' -- 'ALL': Xóa sạch; '1,2': Xóa ở CN 1 và 2
AS
BEGIN
    SET NOCOUNT ON;
    
    -- 1. Xác định phạm vi xóa
    DECLARE @TargetBranches TABLE (branch_id INT);

    IF @branch_list = 'ALL' OR @branch_list IS NULL
    BEGIN
        INSERT INTO @TargetBranches (branch_id)
        SELECT branch_id FROM dbo.Offer WHERE product_id = @product_id;
    END
    ELSE
    BEGIN
        INSERT INTO @TargetBranches (branch_id)
        SELECT CAST(value AS INT) FROM STRING_SPLIT(@branch_list, ',');
    END

    -- 2. Kiểm tra ràng buộc đơn hàng (Order_Detail)
    -- Nếu sản phẩm ĐANG có trong đơn hàng của các chi nhánh cần xóa -> Báo lỗi
    IF EXISTS (
        SELECT 1 FROM dbo.Order_Detail od
        JOIN @TargetBranches t ON od.branch_id = t.branch_id
        WHERE od.product_id = @product_id
    )
    BEGIN
        THROW 51022, N'Không thể xóa vì sản phẩm đã có đơn hàng tại các chi nhánh được chọn.', 1;
    END

    -- 3. Xóa trong bảng Offer (Ngừng bán tại các chi nhánh này)
    DELETE o
    FROM dbo.Offer o
    JOIN @TargetBranches t ON o.branch_id = t.branch_id
    WHERE o.product_id = @product_id;

    -- 4. Nếu là xóa 'ALL' (hoặc xóa hết Offer cuối cùng), xóa luôn trong bảng Product
    IF @branch_list = 'ALL' OR NOT EXISTS (SELECT 1 FROM dbo.Offer WHERE product_id = @product_id)
    BEGIN
        -- Kiểm tra lại lần cuối các ràng buộc Review (Chỉ check khi xóa gốc Product)
        IF EXISTS (SELECT 1 FROM dbo.Review WHERE product_id = @product_id)
            THROW 51023, N'Sản phẩm đã có đánh giá, không thể xóa khỏi danh mục gốc.', 1;

        DELETE FROM dbo.Product WHERE product_id = @product_id;
        SELECT N'Đã xóa sản phẩm khỏi hệ thống' AS message;
    END
    ELSE
    BEGIN
        SELECT N'Đã ngừng bán sản phẩm tại các chi nhánh đã chọn' AS message;
    END
END;
GO