USE BrewAndBite;
GO

-- =============================================
-- File: 12_triggers.sql
-- Yêu cầu: 2.2. Viết Trigger
-- Mô tả: Các trigger tự động hóa nghiệp vụ (Tính điểm, Kiểm tra quyền...)
-- =============================================

-- 1. Trigger Tự động cộng điểm Loyalty khi đơn hàng hoàn thành
-- Logic: 10,000 VNĐ = 1 điểm
CREATE OR ALTER TRIGGER trg_Update_Loyalty_Points
ON dbo.Orders
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Chỉ chạy khi cột 'status' bị thay đổi
    IF NOT UPDATE(status) RETURN;

    -- Tìm các đơn hàng vừa chuyển sang trạng thái 'completed'
    -- (Bảng Inserted chứa giá trị MỚI, Deleted chứa giá trị CŨ)
    DECLARE @CompletedOrders TABLE (customer_id INT, total_amount DECIMAL(12,2));

    INSERT INTO @CompletedOrders (customer_id, total_amount)
    SELECT i.customer_id, i.total_base_price
    FROM Inserted i
    JOIN Deleted d ON i.order_id = d.order_id
    WHERE i.status = 'completed'  -- Trạng thái mới là Hoàn thành
      AND d.status <> 'completed'; -- Trạng thái cũ KHÔNG phải Hoàn thành (tránh cộng lặp)

    -- Thực hiện cộng điểm cho Khách hàng
    IF EXISTS (SELECT 1 FROM @CompletedOrders)
    BEGIN
        UPDATE c
        SET c.loyalty_points = c.loyalty_points + CAST(temp.total_amount / 10000 AS INT) 
        FROM dbo.Customer c
        JOIN @CompletedOrders temp ON c.customer_id = temp.customer_id;
    END
END;
GO

-- 2. (Nếu bạn muốn gộp Trigger kiểm tra quyền Manager vào đây luôn cũng được)
-- Trigger: trg_Check_Product_Manager_Permission
CREATE OR ALTER TRIGGER trg_Check_Product_Manager_Permission
ON dbo.Product
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Inserted) RETURN;

    IF EXISTS (
        SELECT 1 
        FROM Inserted i
        LEFT JOIN dbo.Store_Personnel sp ON i.last_modified_by = sp.user_id
        WHERE i.last_modified_by IS NOT NULL 
          AND (sp.personnel_id IS NULL OR sp.role_in_store <> 'manager')
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51000, N'Lỗi phân quyền (Trigger): Chỉ Quản lý (Manager) mới được phép thêm hoặc cập nhật sản phẩm.', 1;
    END
END;
GO

-- =============================================
-- Trigger: trg_Check_Product_Manager_Permission
-- Mục đích: Yêu cầu 2.2 - Ràng buộc nghiệp vụ
-- Mô tả: Chỉ cho phép Store Personnel có role 'manager' được thêm/sửa sản phẩm
-- =============================================
CREATE OR ALTER TRIGGER trg_Check_Product_Manager_Permission
ON dbo.Product
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Nếu không có dòng nào bị thay đổi thì thoát
    IF NOT EXISTS (SELECT 1 FROM Inserted) RETURN;

    -- Kiểm tra quyền hạn
    -- Logic: Tìm xem có dòng nào mà người sửa (last_modified_by) KHÔNG PHẢI là manager không
    IF EXISTS (
        SELECT 1 
        FROM Inserted i
        -- Join với Store_Personnel để lấy role cụ thể
        LEFT JOIN dbo.Store_Personnel sp ON i.last_modified_by = sp.user_id
        WHERE i.last_modified_by IS NOT NULL -- Bỏ qua nếu là hệ thống tự chạy (NULL)
          AND (
              sp.personnel_id IS NULL             -- Người này không phải nhân viên cửa hàng
              OR sp.role_in_store <> 'manager'    -- Là nhân viên nhưng không phải quản lý
          )
    )
    BEGIN
        -- Nếu vi phạm: Hủy giao dịch và báo lỗi
        ROLLBACK TRANSACTION;
        THROW 51000, N'Lỗi phân quyền (Trigger): Chỉ Quản lý (Manager) mới được phép thêm hoặc cập nhật sản phẩm.', 1;
    END
END;
GO
