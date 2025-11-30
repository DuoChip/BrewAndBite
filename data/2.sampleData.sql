USE BrewAndBite;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    PRINT N'>>> BẮT ĐẦU NẠP DỮ LIỆU MẪU (CHUẨN REPORT)...';

    -- =============================================
    -- 1. [User] (Bỏ Username, dùng Email làm định danh)
    -- =============================================
    INSERT INTO dbo.[User] (Email, Password, First_Name, Last_Name, Role)
    VALUES
      (N'manager@brewandbite.com', N'123456', N'Quản', N'Lý', N'Store_Personnel'),
      (N'staff1@brewandbite.com',  N'123456', N'Nhân', N'Viên 1', N'Store_Personnel'),
      (N'staff2@brewandbite.com',  N'123456', N'Nhân', N'Viên 2', N'Store_Personnel'),
      (N'admin@brewandbite.com',   N'123456', N'Admin', N'Hệ Thống', N'Admin'),
      (N'shipper1@brewandbite.com',N'123456', N'Giao', N'Hàng 1', N'Shipper'),
      (N'shipper2@brewandbite.com',N'123456', N'Giao', N'Hàng 2', N'Shipper'),
      (N'customer1@gmail.com',     N'123456', N'Nguyễn', N'Văn A', N'Customer'),
      (N'customer2@gmail.com',     N'123456', N'Trần', N'Thị B', N'Customer'),
      (N'customer3@gmail.com',     N'123456', N'Lê', N'Văn C', N'Customer'),
      (N'customer4@gmail.com',     N'123456', N'Phạm', N'Thị D', N'Customer'),
      (N'customer5@gmail.com',     N'123456', N'Hoàng', N'Văn E', N'Customer');

    -- =============================================
    -- 2. Phone_number (Đa trị)
    -- =============================================
    INSERT INTO dbo.Phone_number (User_ID, Phone_no_User)
    SELECT User_ID, N'090' + RIGHT('0000000' + CAST(User_ID AS NVARCHAR), 7)
    FROM dbo.[User];

    -- =============================================
    -- 3. Region
    -- =============================================
    INSERT INTO dbo.Region (Region_Name, City, District, Ward)
    VALUES 
      (N'Quận 1 - Trung tâm', N'Hồ Chí Minh', N'Quận 1', N'Bến Nghé'),
      (N'Quận 3 - Văn hóa',   N'Hồ Chí Minh', N'Quận 3', N'Võ Thị Sáu'),
      (N'Quận 7 - Phú Mỹ Hưng',N'Hồ Chí Minh', N'Quận 7', N'Tân Phong'),
      (N'Thủ Đức - Làng ĐH',  N'Hồ Chí Minh', N'Thủ Đức', N'Linh Trung'),
      (N'Bình Thạnh - Hàng Xanh',N'Hồ Chí Minh', N'Bình Thạnh', N'Phường 25');

    -- Lấy ID để dùng sau
    DECLARE @R1 INT = (SELECT TOP 1 Region_ID FROM dbo.Region WHERE District = N'Quận 1');
    DECLARE @R2 INT = (SELECT TOP 1 Region_ID FROM dbo.Region WHERE District = N'Quận 3');
    DECLARE @R3 INT = (SELECT TOP 1 Region_ID FROM dbo.Region WHERE District = N'Quận 7');
    DECLARE @R4 INT = (SELECT TOP 1 Region_ID FROM dbo.Region WHERE District = N'Thủ Đức');
    DECLARE @R5 INT = (SELECT TOP 1 Region_ID FROM dbo.Region WHERE District = N'Bình Thạnh');

    -- =============================================
    -- 4. Address
    -- =============================================
    INSERT INTO dbo.Address (Region_ID, House_number, Street_name)
    VALUES 
      (@R1, N'12A', N'Nguyễn Huệ'), -- Địa chỉ CN Q1
      (@R2, N'45',  N'Võ Văn Tần'), -- Địa chỉ CN Q3
      (@R3, N'8',   N'Nguyễn Văn Linh'), -- Địa chỉ CN Q7
      (@R4, N'100', N'Võ Văn Ngân'), -- Địa chỉ CN Thủ Đức
      (@R5, N'22',  N'Điện Biên Phủ'), -- Địa chỉ CN Bình Thạnh
      (@R1, N'50',  N'Lê Lợi'),      -- Nhà khách 1
      (@R2, N'10',  N'Cách Mạng T8'), -- Nhà khách 2
      (@R3, N'CC Sky Garden', N'Phạm Văn Nghị'), -- Nhà khách 3
      (@R4, N'KTX Khu A', N'Đường 621'), -- Nhà khách 4
      (@R5, N'15',  N'D2');          -- Nhà khách 5

    -- =============================================
    -- 5. Branch
    -- =============================================
    INSERT INTO dbo.Branch (Name, Phone_number, Open_Working_Time, Close_Working_time, Status, Address)
    VALUES
      (N'Brew & Bite Quận 1',      '0281001', '07:00', '22:00', N'mở cửa', (SELECT TOP 1 Address_ID FROM Address WHERE House_number=N'12A')),
      (N'Brew & Bite Quận 3',      '0281002', '07:00', '22:00', N'mở cửa', (SELECT TOP 1 Address_ID FROM Address WHERE House_number=N'45')),
      (N'Brew & Bite Quận 7',      '0281003', '07:00', '22:00', N'mở cửa', (SELECT TOP 1 Address_ID FROM Address WHERE House_number=N'8')),
      (N'Brew & Bite Thủ Đức',     '0281004', '07:00', '21:00', N'mở cửa', (SELECT TOP 1 Address_ID FROM Address WHERE House_number=N'100')),
      (N'Brew & Bite Bình Thạnh',  '0281005', '07:00', '21:00', N'mở cửa', (SELECT TOP 1 Address_ID FROM Address WHERE House_number=N'22'));

    -- =============================================
    -- 6. Category & Product
    -- =============================================
    INSERT INTO dbo.Category (Name, Description)
    VALUES (N'Cà phê', N'Hạt Arabica & Robusta'), (N'Trà', N'Lá trà tươi'), (N'Bánh', N'Bánh ngọt Pháp'), (N'Sinh tố', N'Trái cây tươi'), (N'Đá xay', N'Mát lạnh');

    INSERT INTO dbo.Product (Name, Description, Base_price, Status)
    VALUES
      (N'Cà phê đen đá',  N'Đậm đà hương vị Việt', 29000, N'Đang bán'),
      (N'Cà phê sữa',     N'Ngọt ngào sữa đặc',    35000, N'Đang bán'),
      (N'Trà đào cam sả', N'Thanh mát giải nhiệt', 45000, N'Đang bán'),
      (N'Trà sữa Olong nướng', N'Trà sữa thơm ngon', 45000, N'Đang bán'),
      (N'Croissant',      N'Bánh sừng trâu bơ Pháp', 30000, N'Đang bán'),
      (N'Sinh tố bơ',     N'Béo ngậy',             50000, N'Đang bán');

    -- Belong_to
    INSERT INTO dbo.Belong_to (Product_ID, Category_ID)
    SELECT p.Product_ID, c.Category_ID
    FROM dbo.Product p JOIN dbo.Category c ON 
    (p.Name LIKE N'%Cà phê%' AND c.Name = N'Cà phê') OR
    (p.Name LIKE N'%Trà%' AND c.Name = N'Trà') OR
    (p.Name LIKE N'%Trà sữa%' AND c.Name = N'Trà sữa') OR
    (p.Name LIKE N'%Sinh tố%' AND c.Name = N'Sinh tố') OR
    (p.Name LIKE N'%Bánh%' AND c.Name = N'Bánh');

    -- =============================================
    -- 7. Offer (Phân phối SP về CN)
    -- =============================================
    INSERT INTO dbo.Offer (Product_ID, Branch_ID, Stock_Quantity)
    SELECT p.Product_ID, b.Branch_ID, 100
    FROM dbo.Product p CROSS JOIN dbo.Branch b;

    -- =============================================
    -- 8. Subclasses: Customer, Shipper, Store_Personnel
    -- =============================================
    -- Customer
    INSERT INTO dbo.Customer (Customer_ID, Loyalty_points, Register_date)
    SELECT User_ID, 0, GETDATE() 
    FROM dbo.[User];

    -- Shipper
    INSERT INTO dbo.Shipper (Shipper_ID, Plate_No, Address, Active_status)
    SELECT User_ID, N'59-X' + CAST(User_ID AS NVARCHAR), N'Kho Shipper', 1 
    FROM dbo.[User] WHERE Role = N'Shipper';

    -- Store_Personnel
    INSERT INTO dbo.Store_Personnel (Store_Personnel_ID, Role, Address, Work_at_Branch_ID)
    SELECT 
        User_ID, 
        CASE 
            WHEN Email LIKE 'manager%' THEN N'Manager'
            WHEN Email LIKE 'support%' THEN N'Support' -- Định danh Support
            WHEN Email LIKE 'admin%'   THEN N'Admin'   -- Định danh Admin
            ELSE N'Staff'                              -- Còn lại là Staff
        END,
        N'Nhà nhân viên',
        (SELECT TOP 1 Branch_ID FROM dbo.Branch) -- Gán tạm vào chi nhánh đầu tiên (Trụ sở)
    FROM dbo.[User] 
    WHERE Role IN (N'Store_Personnel', N'Admin');

    -- =============================================
    -- 9. Has (Customer - Address) [NEW TABLE]
    -- =============================================
    INSERT INTO dbo.Has (Customer_ID, Has_Address)
    SELECT c.Customer_ID, a.Address_ID
    FROM dbo.Customer c
    CROSS JOIN (SELECT TOP 5 Address_ID FROM Address WHERE House_number NOT IN (N'12A',N'45',N'8',N'100',N'22')) a
    WHERE c.Customer_ID % 5 = a.Address_ID % 5; -- Chia ngẫu nhiên

    -- =============================================
    -- 10. Introduce
    -- =============================================
    INSERT INTO dbo.Introduce (Referrer_ID, Invitee_ID)
    SELECT TOP 2 c1.Customer_ID, c2.Customer_ID
    FROM dbo.Customer c1 JOIN dbo.Customer c2 ON c1.Customer_ID < c2.Customer_ID
    ORDER BY c1.Customer_ID;

    -- =============================================
    -- 11. Voucher & Apply
    -- =============================================
    -- Lấy Manager ID để làm người release
    DECLARE @MgrID INT = (SELECT TOP 1 Store_Personnel_ID FROM dbo.Store_Personnel WHERE Role = N'Manager');

    INSERT INTO dbo.Voucher (Name, Discount_rate, Condition, Validity_Start_date, Validity_End_date, Release_Quantity, Release_Store_Personnel_ID)
    VALUES
      (N'WELCOME10', 10, N'Thành viên mới', '2025-01-01', '2025-12-31', 1000, @MgrID),
      (N'TET2025',   20, N'Mừng xuân',      '2025-01-01', '2025-02-28', 500,  @MgrID),
      (N'SUMMER15',  15, N'Hè sảng khoái',  '2025-06-01', '2025-08-31', 500,  @MgrID),
      (N'VIP50',     50, N'Khách VIP',      '2025-01-01', '2025-12-31', 100,  @MgrID),
      (N'FREESHIP',  100,N'Miễn phí ship',  '2025-01-01', '2025-12-31', 2000, @MgrID),
      (N'BACK2SCHOOL',  25,N'Back to School',  '2025-09-01', '2025-12-31', 2000, @MgrID),
      (N'YEAREND',  20,N'Mừng cuối năm',  '2025-11-30', '2025-12-31', 2000, @MgrID),
      ('VIP_LOYALTY_10', 10, N'Ưu đãi khách hàng thân thiết (Tự động áp dụng)', '2024-01-01', '2099-12-31', 999999, @MgrID);

    INSERT INTO dbo.Apply (Voucher_ID, Brand_ID, Quantity)
    SELECT v.Voucher_ID, b.Branch_ID, 50
    FROM dbo.Voucher v CROSS JOIN dbo.Branch b;

    -- =============================================
    -- 12. Order, Delivered_to, Include, Payment, Paid_by
    -- =============================================
    -- Tạo 5 đơn hàng mẫu
    DECLARE @CustID INT = (SELECT TOP 1 Customer_ID FROM dbo.Customer);
    DECLARE @BranchID INT = (SELECT TOP 1 Branch_ID FROM dbo.Branch);
    
    -- Loop tạo 5 đơn
    DECLARE @i INT = 1;
    WHILE @i <= 5
    BEGIN
        INSERT INTO dbo.[Order] (Order_time, Note, Branch_ID, Status, Place_Customer_ID)
        VALUES (GETDATE(), N'Đơn hàng số ' + CAST(@i AS NVARCHAR), @BranchID, N'đã đặt', @CustID);
        
        DECLARE @OrderID INT = SCOPE_IDENTITY();
        
        -- Delivered_to: Lấy địa chỉ của khách
        INSERT INTO dbo.Delivered_to (Order_ID, Delivered_to_Address)
        SELECT TOP 1 @OrderID, Has_Address FROM dbo.Has WHERE Customer_ID = @CustID;

        -- Include: Mua 2 món
        INSERT INTO dbo.Include (Order_ID, Product_ID, Quantity)
        SELECT TOP 2 @OrderID, Product_ID, 1 FROM dbo.Product ORDER BY NEWID();

        -- Payment & Paid_by
        INSERT INTO dbo.Payment (Method, Status, Charge_date)
        VALUES (N'Tiền mặt', N'Thành công', GETDATE());
        
        DECLARE @PayID INT = SCOPE_IDENTITY();
        INSERT INTO dbo.Paid_by (Order_ID, Payment_ID) VALUES (@OrderID, @PayID);

        SET @i = @i + 1;
    END

    -- =============================================
    -- 13. Delivery_record (Đã tích hợp Has_Order_ID)
    -- =============================================
    DECLARE @ShipID INT = (SELECT TOP 1 Shipper_ID FROM dbo.Shipper);
    
    INSERT INTO dbo.Delivery_record (Start_time, Delivered_time, Status, Note, Deliver_Shipper_ID, Has_Order_ID)
    SELECT DATEADD(MINUTE, -30, GETDATE()), GETDATE(), N'Hoàn thành', N'Giao đúng giờ', @ShipID, Order_ID
    FROM dbo.[Order];

    -- =============================================
    -- 14. Use (Voucher)
    -- =============================================
    INSERT INTO dbo.[Use] (Order_ID, Voucher_ID)
    SELECT TOP 2 Order_ID, (SELECT TOP 1 Voucher_ID FROM dbo.Voucher WHERE Name = N'WELCOME10')
    FROM dbo.[Order];

    -- =============================================
    -- 15. Handle & Review
    -- =============================================
    INSERT INTO dbo.Handle (Order_ID, Store_Personnel_ID)
    SELECT Order_ID, (SELECT TOP 1 Store_Personnel_ID FROM dbo.Store_Personnel WHERE Role=N'Manager')
    FROM dbo.[Order];

    INSERT INTO dbo.Review (Customer_ID, Product_ID, Content, Rating, Date)
    SELECT TOP 3 @CustID, Product_ID, N'Rất ngon!', 5, GETDATE()
    FROM dbo.Product;

    COMMIT TRANSACTION;
    PRINT N'>>> ĐÃ NẠP DỮ LIỆU THÀNH CÔNG!';

END TRY
BEGIN CATCH
    PRINT N'*** LỖI ROLLBACK ***';
    PRINT ERROR_MESSAGE();
    ROLLBACK TRANSACTION;
END CATCH;

SET XACT_ABORT OFF;
SET NOCOUNT OFF;
GO