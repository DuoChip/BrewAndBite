USE BrewAndBite;
GO

-- =============================================
-- 1. SP_User_Login
-- Thay đổi:
-- - Bỏ cột Username trong SELECT
-- - Sửa tên cột Role trong bảng Store_Personnel
-- - Sửa điều kiện JOIN (dựa trên cấu trúc kế thừa mới)
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_User_Login
    @email NVARCHAR(150),
    @password NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra đầu vào
    IF @email IS NULL OR LTRIM(RTRIM(@email)) = ''
        THROW 51000, N'Email không được để trống', 1;
    IF @password IS NULL OR LTRIM(RTRIM(@password)) = ''
        THROW 51001, N'Mật khẩu không được để trống', 1;

    -- Truy vấn đăng nhập
    SELECT 
        u.User_ID,
        u.Email,
        u.Role,         -- Role hệ thống (User)
        u.First_Name,
        u.Last_Name,
        c.Customer_ID,
        
        -- Lấy Role cửa hàng nếu có (đặt alias là Role_in_store để frontend dễ dùng)
        sp.Role AS Role_in_store 
    FROM dbo.[User] u
    -- Join với Customer: PK của Customer là Customer_ID (cũng là User_ID)
    LEFT JOIN dbo.Customer c ON u.User_ID = c.Customer_ID
    -- Join với Store_Personnel: PK là Store_Personnel_ID (cũng là User_ID)
    LEFT JOIN dbo.Store_Personnel sp ON u.User_ID = sp.Store_Personnel_ID
    WHERE u.Email = @email
      AND u.Password = @password;
END;
GO

-- =============================================
-- 2. SP_User_Register
-- Thay đổi:
-- - Bỏ logic sinh Username
-- - Insert vào cột Phone_no_User (tên mới)
-- - Insert vào Customer với Customer_ID = User_ID
-- =============================================
CREATE OR ALTER PROCEDURE dbo.sp_User_Register
    @full_name NVARCHAR(150),
    @email NVARCHAR(150),
    @password NVARCHAR(200),
    @phone NVARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- Validation
    IF @email IS NULL OR LTRIM(RTRIM(@email)) = ''
        THROW 51100, N'Email không được để trống.', 1;
    IF CHARINDEX('@', @email) = 0
        THROW 51101, N'Email không hợp lệ.', 1;
    IF @password IS NULL OR LTRIM(RTRIM(@password)) = ''
        THROW 51102, N'Mật khẩu không được để trống.', 1;
    IF @full_name IS NULL OR LTRIM(RTRIM(@full_name)) = ''
        THROW 51103, N'Họ tên không được để trống.', 1;

    BEGIN TRANSACTION;
    BEGIN TRY
        -- 1) Kiểm tra Email đã tồn tại?
        IF EXISTS (SELECT 1 FROM dbo.[User] WHERE Email = @email)
            THROW 51110, N'Email đã được sử dụng.', 1;

        -- 2) Tách tên: First_Name và Last_Name
        DECLARE @firstName NVARCHAR(80), @lastName NVARCHAR(80);
        DECLARE @revPos INT = CHARINDEX(' ', REVERSE(LTRIM(RTRIM(@full_name))));

        IF @revPos = 0
        BEGIN
            SET @firstName = LTRIM(RTRIM(@full_name));
            SET @lastName = N'';
        END
        ELSE
        BEGIN
            DECLARE @pos INT = LEN(LTRIM(RTRIM(@full_name))) - @revPos + 2;
            SET @firstName = LTRIM(RTRIM(SUBSTRING(@full_name, @pos, LEN(@full_name) - @pos + 1)));
            SET @lastName = LTRIM(RTRIM(LEFT(@full_name, @pos - 1)));
        END

        -- 3) Lưu user vào DB (Bỏ cột Username)
        INSERT INTO dbo.[User] (Email, Password, First_Name, Last_Name, Role)
        VALUES (@email, @password, @firstName, @lastName, N'Customer');

        DECLARE @newUserID INT = SCOPE_IDENTITY();

        -- 4) Thêm số điện thoại (Sửa tên cột thành Phone_no_User)
        IF @phone IS NOT NULL AND LTRIM(RTRIM(@phone)) <> ''
            INSERT INTO dbo.Phone_number (User_ID, Phone_no_User) VALUES (@newUserID, @phone);

        -- 5) Tạo Customer (Customer_ID chính là User_ID)
        INSERT INTO dbo.Customer (Customer_ID, Loyalty_points, Register_date)
        VALUES (@newUserID, 0, GETDATE());

        -- 6) Trả về thông tin user vừa tạo
        SELECT 
            u.User_ID,
            u.Email,
            u.Role,
            u.First_Name,
            u.Last_Name,
            c.Customer_ID
        FROM dbo.[User] u
        JOIN dbo.Customer c ON u.User_ID = c.Customer_ID
        WHERE u.User_ID = @newUserID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO