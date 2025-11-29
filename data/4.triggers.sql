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

    -- Bảng tạm lưu danh sách đơn hàng vừa hoàn thành
    DECLARE @CompletedOrders TABLE (Customer_ID INT, Total_Amount DECIMAL(12,2));

    -- [SỬA] Logic lấy dữ liệu
    INSERT INTO @CompletedOrders (Customer_ID, Total_Amount)
    SELECT 
        i.Place_Customer_ID, -- [FIX] Tên cột trong bảng Order mới là Place_Customer_ID
        dbo.fn_CalculateOrderTotalWithDiscount(i.Order_ID) -- [FIX] Tính tổng tiền bằng Function vì không còn cột Total_base_price
    FROM Inserted i
    JOIN Deleted d ON i.Order_ID = d.Order_ID
    WHERE i.Status = N'hoàn thành'       
      AND d.Status <> N'hoàn thành';     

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
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- [FIX] Không còn cột Last_modified_by, ta lấy UserID từ Session Context
    -- (Giá trị này được truyền vào từ Stored Procedure sp_Add_Product / sp_Update_Product)
    DECLARE @CurrentUserID INT;
    SET @CurrentUserID = CAST(SESSION_CONTEXT(N'user_id') AS INT);

    -- Nếu thao tác trực tiếp bằng câu lệnh SQL mà quên set Context -> Chặn để bảo mật (hoặc cho qua tùy bạn)
    -- Ở đây mình chặn để đảm bảo quy trình.
    IF @CurrentUserID IS NULL
    BEGIN
        -- Nếu bạn muốn test bằng tay dễ dàng, có thể comment đoạn ROLLBACK này lại.
        -- Nhưng đúng logic nghiệp vụ thì phải chặn.
        ROLLBACK TRANSACTION;
        THROW 51000, N'Lỗi bảo mật: Không xác định được người dùng (Thiếu Session Context).', 1;
        RETURN;
    END

    -- Kiểm tra quyền: Người này có phải là Manager trong bảng Store_Personnel không?
    IF NOT EXISTS (
        SELECT 1 
        FROM dbo.Store_Personnel 
        WHERE Store_Personnel_ID = @CurrentUserID 
          AND Role = N'Manager' -- [FIX] Tên cột trong bảng mới là Role (không phải Role_in_store)
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51000, N'Lỗi phân quyền (Trigger): Chỉ Quản lý (Manager) mới được phép thay đổi dữ liệu sản phẩm.', 1;
    END
END;
GO

-- VÍ DỤ
-- Ví dụ: Giả lập đang đăng nhập là Manager (ID 1000)
-- EXEC sp_set_session_context 'user_id', 1000;

-- Sau đó mới chạy lệnh Insert/Update
-- UPDATE Product SET Base_price = 30000 WHERE Product_ID = 200;