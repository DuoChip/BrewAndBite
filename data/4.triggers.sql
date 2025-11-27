USE BrewAndBite;
GO

-- =============================================
-- Trigger 1: Tự động cộng điểm Loyalty khi đơn hàng hoàn thành
-- Logic: 10,000 VNĐ = 1 điểm
-- =============================================
CREATE OR ALTER TRIGGER trg_Update_Loyalty_Points
ON dbo.[Order]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Chỉ chạy khi cột 'Status' bị thay đổi
    IF NOT UPDATE(Status) RETURN;

    -- Bảng Inserted chứa giá trị MỚI, Deleted chứa giá trị CŨ
    -- Lưu ý: Dữ liệu mẫu dùng N'hoàn thành', code cũ dùng 'completed'. 
    -- Đã sửa thành N'hoàn thành' để khớp dữ liệu.
    DECLARE @CompletedOrders TABLE (Customer_ID INT, Total_Amount DECIMAL(12,2));

    INSERT INTO @CompletedOrders (Customer_ID, Total_Amount)
    SELECT i.Customer_ID, i.Total_base_price
    FROM Inserted i
    JOIN Deleted d ON i.Order_ID = d.Order_ID
    WHERE i.Status = N'hoàn thành'       -- Trạng thái MỚI
      AND d.Status <> N'hoàn thành';     -- Trạng thái CŨ (tránh cộng lặp)

    -- Thực hiện cộng điểm cho Khách hàng
    IF EXISTS (SELECT 1 FROM @CompletedOrders)
    BEGIN
        UPDATE c
        SET c.Loyalty_points = c.Loyalty_points + CAST(temp.Total_Amount / 10000 AS INT) 
        FROM dbo.Customer c
        JOIN @CompletedOrders temp ON c.Customer_ID = temp.Customer_ID;
    END
END;
GO

-- =============================================
-- Trigger 2: Ràng buộc nghiệp vụ (Phân quyền Product)
-- Mô tả: Chỉ Manager mới được phép thêm/sửa sản phẩm
-- =============================================
CREATE OR ALTER TRIGGER trg_Check_Product_Manager_Permission
ON dbo.Product
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Inserted) RETURN;

    -- Kiểm tra: Nếu người sửa (Last_modified_by) không phải Manager
    IF EXISTS (
        SELECT 1 
        FROM Inserted i
        -- Join với Store_Personnel thông qua User_ID
        LEFT JOIN dbo.Store_Personnel sp ON i.Last_modified_by = sp.User_ID
        WHERE i.Last_modified_by IS NOT NULL 
          AND (
              sp.Personnel_ID IS NULL             -- Không phải nhân viên
              OR sp.Role_in_store <> N'Manager'   -- Có phải là Manager không? (Lưu ý case-sensitive tùy collation)
          )
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51000, N'Lỗi phân quyền (Trigger): Chỉ Quản lý (Manager) mới được phép thêm hoặc cập nhật sản phẩm.', 1;
    END
END;
GO