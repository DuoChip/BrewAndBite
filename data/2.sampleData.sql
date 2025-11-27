USE BrewAndBite;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON; -- tự rollback nếu có lỗi

BEGIN TRY
    BEGIN TRANSACTION;

    PRINT N'>>> BẮT ĐẦU NẠP DỮ LIỆU MẪU (SAFE MODE)...';

    -- ==========================
    -- OPTION (DEV): Nếu muốn xóa dữ liệu cũ và reset identity, bỏ comment các dòng sau
    -- (Chỉ dùng trên môi trường dev/test; TRUNCATE yêu cầu không có FK ràng buộc đang active)
    -- ==========================
    /*
    -- Tắt kiểm tra ràng buộc tạm thời
    EXEC sp_MSforeachtable 'ALTER TABLE ? NOCHECK CONSTRAINT ALL';

    TRUNCATE TABLE [Use];
    TRUNCATE TABLE [Has];
    TRUNCATE TABLE Delivery_record;
    TRUNCATE TABLE Payment;
    TRUNCATE TABLE [Include];
    TRUNCATE TABLE [Order];
    TRUNCATE TABLE Assign_to;
    TRUNCATE TABLE Shipper;
    TRUNCATE TABLE Store_Personnel;
    TRUNCATE TABLE Introduce;
    TRUNCATE TABLE Customer;
    TRUNCATE TABLE Phone_number;
    TRUNCATE TABLE [User];
    TRUNCATE TABLE Apply;
    TRUNCATE TABLE Voucher;
    TRUNCATE TABLE Offer;
    TRUNCATE TABLE Belong_to;
    TRUNCATE TABLE Product;
    TRUNCATE TABLE Category;
    TRUNCATE TABLE Branch;
    TRUNCATE TABLE Address;
    TRUNCATE TABLE Region;

    -- Reset identity seeds
    DBCC CHECKIDENT ('Region', RESEED, 0);
    DBCC CHECKIDENT ('Address', RESEED, 0);
    DBCC CHECKIDENT ('Branch', RESEED, 0);
    DBCC CHECKIDENT ('Category', RESEED, 0);
    DBCC CHECKIDENT ('Product', RESEED, 0);
    DBCC CHECKIDENT ('Belong_to', RESEED, 0);
    DBCC CHECKIDENT ('Offer', RESEED, 0);
    DBCC CHECKIDENT ('Voucher', RESEED, 0);
    DBCC CHECKIDENT ('Apply', RESEED, 0);
    DBCC CHECKIDENT ('[User]', RESEED, 999); -- nếu bạn muốn user bắt đầu từ 1000, điều chỉnh
    DBCC CHECKIDENT ('Phone_number', RESEED, 0);
    DBCC CHECKIDENT ('Customer', RESEED, 0);
    DBCC CHECKIDENT ('Introduce', RESEED, 0);
    DBCC CHECKIDENT ('Store_Personnel', RESEED, 0);
    DBCC CHECKIDENT ('Shipper', RESEED, 0);
    DBCC CHECKIDENT ('Assign_to', RESEED, 0);
    DBCC CHECKIDENT ('[Order]', RESEED, 8999);
    DBCC CHECKIDENT ('Include', RESEED, 0);
    DBCC CHECKIDENT ('Payment', RESEED, 6999);
    DBCC CHECKIDENT ('Delivery_record', RESEED, 7999);
    DBCC CHECKIDENT ('Has', RESEED, 0);
    DBCC CHECKIDENT ('[Use]', RESEED, 0);

    -- Bật lại constraint
    EXEC sp_MSforeachtable 'ALTER TABLE ? WITH CHECK CHECK CONSTRAINT ALL';
    */

    -- ==========================
    -- 1) REGION
    -- ==========================
    INSERT INTO dbo.Region (Region_Name, City, District, Ward)
    VALUES 
      (N'Quận 1 - Bến Nghé',      N'Hồ Chí Minh', N'Quận 1',     N'Bến Nghé'),
      (N'Quận 3 - Võ Thị Sáu',     N'Hồ Chí Minh', N'Quận 3',     N'Võ Thị Sáu'),
      (N'Quận 7 - Tân Phong',      N'Hồ Chí Minh', N'Quận 7',     N'Tân Phong'),
      (N'Thủ Đức - Linh Trung',    N'Hồ Chí Minh', N'Thủ Đức',    N'Linh Trung'),
      (N'Bình Thạnh - Phường 25',  N'Hồ Chí Minh', N'Bình Thạnh', N'Phường 25');

    -- Lấy ID vùng bằng tên để dùng sau (không dựa vào giá trị identity cứng)
    DECLARE @R1 INT = (SELECT TOP 1 Region_ID FROM dbo.Region WHERE Region_Name = N'Quận 1 - Bến Nghé');
    DECLARE @R2 INT = (SELECT TOP 1 Region_ID FROM dbo.Region WHERE Region_Name = N'Quận 3 - Võ Thị Sáu');
    DECLARE @R3 INT = (SELECT TOP 1 Region_ID FROM dbo.Region WHERE Region_Name = N'Quận 7 - Tân Phong');
    DECLARE @R4 INT = (SELECT TOP 1 Region_ID FROM dbo.Region WHERE Region_Name = N'Thủ Đức - Linh Trung');
    DECLARE @R5 INT = (SELECT TOP 1 Region_ID FROM dbo.Region WHERE Region_Name = N'Bình Thạnh - Phường 25');

    -- ==========================
    -- 2) ADDRESS
    -- ==========================
    INSERT INTO dbo.Address (Region_ID, House_number, Street_name)
    VALUES 
      (@R1, N'12A', N'Nguyễn Huệ'),
      (@R2, N'45',  N'Võ Văn Tần'),
      (@R3, N'8',   N'Nguyễn Văn Linh'),
      (@R4, N'100', N'Võ Văn Ngân'),
      (@R5, N'22',  N'Điện Biên Phủ');

    -- Lấy Address_ID theo trường hợp cụ thể
    DECLARE @A1 INT = (SELECT TOP 1 Address_ID FROM dbo.Address WHERE Region_ID = @R1 AND House_number = N'12A' AND Street_name = N'Nguyễn Huệ');
    DECLARE @A2 INT = (SELECT TOP 1 Address_ID FROM dbo.Address WHERE Region_ID = @R2 AND House_number = N'45' AND Street_name = N'Võ Văn Tần');
    DECLARE @A3 INT = (SELECT TOP 1 Address_ID FROM dbo.Address WHERE Region_ID = @R3 AND House_number = N'8' AND Street_name = N'Nguyễn Văn Linh');
    DECLARE @A4 INT = (SELECT TOP 1 Address_ID FROM dbo.Address WHERE Region_ID = @R4 AND House_number = N'100' AND Street_name = N'Võ Văn Ngân');
    DECLARE @A5 INT = (SELECT TOP 1 Address_ID FROM dbo.Address WHERE Region_ID = @R5 AND House_number = N'22' AND Street_name = N'Điện Biên Phủ');

    -- ==========================
    -- 3) BRANCH
    -- ==========================
    INSERT INTO dbo.Branch (Name, Phone_number, Working_time, Status, Address_ID)
    VALUES
      (N'Brew & Bite Quận 1',      '0281234567', '07:00-22:00', N'mở cửa', @A1),
      (N'Brew & Bite Quận 3',      '0281234568', '07:00-22:00', N'mở cửa', @A2),
      (N'Brew & Bite Quận 7',      '0281234569', '07:00-22:00', N'mở cửa', @A3),
      (N'Brew & Bite Thủ Đức',     '0281234570', '07:00-21:00', N'mở cửa', @A4),
      (N'Brew & Bite Bình Thạnh',  '0281234571', '07:00-21:00', N'mở cửa', @A5);

    -- Lấy Branch_ID động
    DECLARE @B1 INT = (SELECT TOP 1 Branch_ID FROM dbo.Branch WHERE Name = N'Brew & Bite Quận 1');
    DECLARE @B2 INT = (SELECT TOP 1 Branch_ID FROM dbo.Branch WHERE Name = N'Brew & Bite Quận 3');
    DECLARE @B3 INT = (SELECT TOP 1 Branch_ID FROM dbo.Branch WHERE Name = N'Brew & Bite Quận 7');
    DECLARE @B4 INT = (SELECT TOP 1 Branch_ID FROM dbo.Branch WHERE Name = N'Brew & Bite Thủ Đức');
    DECLARE @B5 INT = (SELECT TOP 1 Branch_ID FROM dbo.Branch WHERE Name = N'Brew & Bite Bình Thạnh');

    -- ==========================
    -- 4) CATEGORY
    -- ==========================
    INSERT INTO dbo.Category (Name, Description)
    VALUES
      (N'Cà phê', N''),
      (N'Trà',   N''),
      (N'Sinh tố',N''),
      (N'Trà sữa',N''),
      (N'Bánh',  N'');

    -- Lấy Category IDs
    DECLARE @CatCoffee INT = (SELECT TOP 1 Category_ID FROM dbo.Category WHERE Name = N'Cà phê');
    DECLARE @CatTea INT = (SELECT TOP 1 Category_ID FROM dbo.Category WHERE Name = N'Trà');
    DECLARE @CatMilkTea INT = (SELECT TOP 1 Category_ID FROM dbo.Category WHERE Name = N'Trà sữa');
    DECLARE @CatSmoothie INT = (SELECT TOP 1 Category_ID FROM dbo.Category WHERE Name = N'Sinh tố');
    DECLARE @CatCake INT = (SELECT TOP 1 Category_ID FROM dbo.Category WHERE Name = N'Bánh');

    -- ==========================
    -- 5) PRODUCT
    -- ==========================
    INSERT INTO dbo.Product (Name, Description, Base_price, Status)
    VALUES
      (N'Cà phê đen đá',  N'Cà phê đen đá truyền thống', 29000, N'Đang bán'),
      (N'Cà phê sữa',     N'Cà phê sữa đá Sài Gòn',      35000, N'Đang bán'),
      (N'Trà đào cam sả', N'Trà đào thanh mát',         45000, N'Đang bán'),
      (N'Trà sữa Olong',  N'Trà sữa Olong nướng',       50000, N'Đang bán'),
      (N'Bánh phô mai',   N'Bánh phô mai béo ngậy',      39000, N'Đang bán');

    -- Map Category (Belong_to) an toàn bằng JOIN name, tránh dựa vào ID cứng
    INSERT INTO dbo.Belong_to (Product_ID, Category_ID)
    SELECT p.Product_ID, c.Category_ID
    FROM dbo.Product p
    JOIN dbo.Category c ON (
        (p.Name LIKE N'%Cà phê%' AND c.Name = N'Cà phê') OR
        (p.Name LIKE N'%Trà sữa%' AND c.Name = N'Trà sữa') OR
        (p.Name LIKE N'%Trà%' AND c.Name = N'Trà') OR
        (p.Name LIKE N'%Sinh tố%' AND c.Name = N'Sinh tố') OR
        (p.Name LIKE N'%Bánh%' AND c.Name = N'Bánh')
    );

    -- ==========================
    -- 6) OFFER (stock per branch) — chèn theo CROSS JOIN giữa product & branch
    -- ==========================
    INSERT INTO dbo.Offer (Product_ID, Branch_ID, Stock_Quantity)
    SELECT p.Product_ID, b.Branch_ID, 100
    FROM dbo.Product p
    CROSS JOIN dbo.Branch b;

    -- ==========================
    -- 7) VOUCHER
    -- ==========================
    INSERT INTO dbo.Voucher (Name, Discount_rate, Condition_text, Validity_start, Validity_end)
    VALUES
      (N'WELCOME10', 10,  N'Giảm 10% cho thành viên mới', '2025-01-01', '2025-12-31'),
      (N'XMAS20',    20,  N'Mừng Giáng Sinh',            '2025-12-24', '2025-12-25'),
      (N'BDAY50',    50,  N'Mừng Sinh nhật',            '2025-01-01', '2026-01-01'),
      (N'FREESHIP', 100,  N'Miễn phí vận chuyển',       '2025-01-01', '2025-12-31'),
      (N'YearEnd', 20,  N'Giảm giá cuối năm',       '2025-11-25', '2025-12-31'),
      (N'VIP30',     30,  N'Dành cho khách VIP',        '2025-01-01', '2025-12-31');

    -- ==========================
    -- 8) APPLY (Voucher -> Branch)
    -- ==========================
    -- Áp dụng cho voucher có trong danh sách (chung các chi nhánh)
    INSERT INTO dbo.Apply (Voucher_ID, Branch_ID, Release_Quantity, Remaining_Quantity)
    SELECT v.Voucher_ID, b.Branch_ID, 50, 50
    FROM dbo.Voucher v
    CROSS JOIN dbo.Branch b
    WHERE v.Name IN (N'WELCOME10', N'XMAS20');

    -- ==========================
    -- 9) USER & PHONE_NUMBER
    -- ==========================
    INSERT INTO dbo.[User] (Username, Email, Password, First_Name, Role)
    VALUES
      (N'manager',  N'manager@brewandbite.com', N'123456', N'Manager',  N'Store_Personnel'),
      (N'staff',    N'staff@brewandbite.com',   N'123456', N'Staff',    N'Store_Personnel'),
      (N'admin',    N'admin@brewandbite.com',   N'123456', N'Admin',    N'Admin'),
      (N'shipper',  N'shipper@brewandbite.com', N'123456', N'Shipper',  N'Shipper'),
      (N'customer', N'customer@gmail.com',      N'123456', N'Customer', N'Customer');

    -- Thêm phone numbers: sử dụng User_ID lấy từ bảng User
    INSERT INTO dbo.Phone_number (User_ID, Phone_no)
    SELECT u.User_ID, N'090' + RIGHT('000' + CAST(ROW_NUMBER() OVER (ORDER BY u.User_ID) AS NVARCHAR(10)), 3)
    FROM dbo.[User] u;

    -- ==========================
    -- 10) CUSTOMER & INTRODUCE
    -- ==========================
    INSERT INTO dbo.Customer (User_ID, Loyalty_points)
    SELECT User_ID, 0 FROM dbo.[User];

    -- Tạo các mối giới thiệu an toàn: chỉ chèn khi các Customer tồn tại
    DECLARE @Cust1 INT = (SELECT TOP 1 c.Customer_ID FROM dbo.Customer c JOIN dbo.[User] u ON c.User_ID = u.User_ID WHERE u.Username = N'customer');
    DECLARE @Cust2 INT = (SELECT TOP 1 c.Customer_ID FROM dbo.Customer c JOIN dbo.[User] u ON c.User_ID = u.User_ID WHERE u.Username = N'customer' AND c.Customer_ID <> @Cust1);
    -- Chỉ chèn nếu tồn tại @Cust1 và @Cust2 (nếu có)
    IF @Cust1 IS NOT NULL AND @Cust2 IS NOT NULL
    BEGIN
        INSERT INTO dbo.Introduce (Introducer_ID, Invitee_ID) VALUES (@Cust1, @Cust2);
    END

    -- ==========================
    -- 11) STORE_PERSONNEL
    -- ==========================
    -- Gán nhân viên cho chi nhánh đầu tiên (an toàn: lấy TOP 1 Branch)
    INSERT INTO dbo.Store_Personnel (User_ID, Role_in_store, Work_at_Branch_ID)
    SELECT u.User_ID,
           CASE WHEN u.Username = N'manager' THEN N'manager'
                WHEN u.Username = N'support' THEN N'support'
                WHEN u.Username = N'admin' THEN N'admin'
                ELSE N'staff' END,
           b.Branch_ID
    FROM dbo.[User] u
    CROSS JOIN (SELECT TOP 1 Branch_ID FROM dbo.Branch ORDER BY Branch_ID) b
    WHERE u.Role IN (N'Store_Personnel', N'Admin', N'staff', N'support');

    -- ==========================
    -- 12) SHIPPER & ASSIGN_TO
    -- ==========================
    INSERT INTO dbo.Shipper (User_ID, Plate_No)
    SELECT u.User_ID, N'59-S1 ' + RIGHT('000' + CAST(ROW_NUMBER() OVER (ORDER BY u.User_ID) AS NVARCHAR(5)), 3)
    FROM dbo.[User] u
    WHERE u.Role = N'Shipper';

    -- Phân công khu vực: phân công top 2 region cho mỗi shipper nếu có
    INSERT INTO dbo.Assign_to (Shipper_ID, Region_ID)
    SELECT s.Shipper_ID, r.Region_ID
    FROM dbo.Shipper s
    CROSS JOIN (SELECT TOP 2 Region_ID FROM dbo.Region ORDER BY Region_ID) r;

    -- ==========================
    -- 13) ORDER & INCLUDE (chi tiết đơn)
    -- ==========================
    -- Tạo một vài đơn mẫu (dùng Customer đầu tiên và Address đầu tiên tồn tại)
    DECLARE @AnyCustomer INT = (SELECT TOP 1 Customer_ID FROM dbo.Customer);
    DECLARE @AnyAddress INT = (SELECT TOP 1 Address_ID FROM dbo.Address);

    IF @AnyCustomer IS NOT NULL AND @AnyAddress IS NOT NULL
    BEGIN
        INSERT INTO dbo.[Order] (Customer_ID, Delivered_To_Address_ID, Total_base_price, Status)
        VALUES 
          (@AnyCustomer, @AnyAddress, 50000, N'hoàn thành'),
          (@AnyCustomer, @AnyAddress, 100000, N'hoàn thành'),
          (@AnyCustomer, @AnyAddress, 30000, N'đang vận chuyển'),
          (@AnyCustomer, @AnyAddress, 45000, N'đã đặt'),
          (@AnyCustomer, @AnyAddress, 60000, N'đã hủy');

        -- Thêm chi tiết món: chỉ chèn Include nếu Offer (product, branch) tồn tại
        DECLARE @FirstOrder INT = (SELECT TOP 1 Order_ID FROM dbo.[Order] ORDER BY Order_ID);
        DECLARE @SecondOrder INT = (SELECT Order_ID FROM dbo.[Order] ORDER BY Order_ID OFFSET 1 ROWS FETCH NEXT 1 ROWS ONLY);

        -- Đơn 1: 1 món — chọn product đầu tiên và branch đầu tiên
        DECLARE @P1 INT = (SELECT TOP 1 Product_ID FROM dbo.Product ORDER BY Product_ID);
        DECLARE @AnyBranch INT = (SELECT TOP 1 Branch_ID FROM dbo.Branch ORDER BY Branch_ID);

        IF EXISTS (SELECT 1 FROM dbo.Offer o WHERE o.Product_ID = @P1 AND o.Branch_ID = @AnyBranch)
        BEGIN
            INSERT INTO dbo.Include (Order_ID, Product_ID, Branch_ID, Quantity, Unit_price)
            VALUES (@FirstOrder, @P1, @AnyBranch, 1, 50000);
        END

        -- Đơn 2: 2 món (Cà phê đen đá, Cà phê sữa) — kiểm tra existence trước
        INSERT INTO dbo.Include (Order_ID, Product_ID, Branch_ID, Quantity, Unit_price)
        SELECT @SecondOrder, p.Product_ID, b.Branch_ID, 1, p.Base_price
        FROM dbo.Product p
        CROSS JOIN (SELECT TOP 1 Branch_ID FROM dbo.Branch ORDER BY Branch_ID) b
        WHERE p.Name IN (N'Cà phê đen đá', N'Cà phê sữa')
          AND EXISTS (SELECT 1 FROM dbo.Offer o WHERE o.Product_ID = p.Product_ID AND o.Branch_ID = b.Branch_ID);
    END

    -- ==========================
    -- 14) PAYMENT & PAID_BY
    -- ==========================
    INSERT INTO dbo.Payment (Order_ID, Method, Status, Amount, Charge_date)
    SELECT o.Order_ID, N'Tiền mặt', N'thành công', o.Total_base_price, GETDATE()
    FROM dbo.[Order] o
    WHERE o.Status <> N'đã hủy';

    -- ==========================
    -- 15) DELIVERY_RECORD & HAS
    -- ==========================
    INSERT INTO dbo.Delivery_record (Status, Start_time, Shipper_ID)
    SELECT N'Delivered', GETDATE(), (SELECT TOP 1 Shipper_ID FROM dbo.Shipper)
    FROM dbo.[Order] WHERE Status = N'hoàn thành';

    -- Link Has: ghép theo thứ tự tồn tại (chỉ khi số lượng phù hợp)
    INSERT INTO dbo.Has (Order_ID, Delivery_ID)
    SELECT o.Order_ID, dr.Delivery_ID
    FROM dbo.[Order] o
    JOIN (
        SELECT Delivery_ID, ROW_NUMBER() OVER (ORDER BY Delivery_ID) as rn
        FROM dbo.Delivery_record
    ) drnum ON o.Order_ID = (
        SELECT Order_ID FROM dbo.[Order] WHERE Status = N'hoàn thành' ORDER BY Order_ID OFFSET drnum.rn-1 ROWS FETCH NEXT 1 ROWS ONLY
    )
    JOIN dbo.Delivery_record dr ON dr.Delivery_ID = drnum.Delivery_ID
    WHERE o.Status = N'hoàn thành';

    -- ==========================
    -- 16) [Use] (voucher usage)
    -- ==========================
    INSERT INTO dbo.[Use] (Order_ID, Voucher_ID, Applied_Amount)
    SELECT TOP 1 o.Order_ID, v.Voucher_ID, 10000
    FROM dbo.[Order] o
    JOIN dbo.Voucher v ON v.Name = N'WELCOME10'
    WHERE o.Status = N'hoàn thành';

    -- ==========================
    -- 17) REVIEW
    -- ==========================
    -- Chèn review mẫu an toàn: chỉ khi Product và Customer tồn tại
    INSERT INTO dbo.Review (Customer_ID, Product_ID, Content, Rating, Review_Date)
    SELECT TOP 3 c.Customer_ID, p.Product_ID, N'Ngon tuyệt!', 5, GETDATE()
    FROM dbo.Customer c
    CROSS JOIN dbo.Product p;

    COMMIT TRANSACTION;
    PRINT N'>>> ĐÃ NẠP DỮ LIỆU THÀNH CÔNG (SAFE)';

END TRY
BEGIN CATCH
    PRINT N'*** LỖI KHI NẠP DỮ LIỆU: ROLLBACK ***';
    PRINT ERROR_MESSAGE();
    ROLLBACK TRANSACTION;
END CATCH;

SET XACT_ABORT OFF;
SET NOCOUNT OFF;
GO
