USE BrewAndBite;
GO

-- =============================================
-- 1. SP_User_Login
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

    -- Truy vấn đăng nhập dựa trên cột Password (Plain text)
    -- Vì bảng User hiện tại chưa có cột Password_hash nên ta dùng trực tiếp cột Password
    SELECT 
        u.User_ID,
        u.Username,
        u.Email,
        u.Role,
        u.First_Name,
        u.Last_Name,
        c.Customer_ID,
        sp.Role_in_store
    FROM dbo.[User] u
    LEFT JOIN dbo.Customer c ON u.User_ID = c.User_ID
    LEFT JOIN dbo.Store_Personnel sp ON u.User_ID = sp.User_ID
    WHERE u.Email = @email
      AND u.Password = @password; -- So khớp mật khẩu
END;
GO

-- =============================================
-- 2. SP_User_Register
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

        -- 3) Tạo username từ email
        DECLARE @base_un NVARCHAR(50) = LEFT(@email, CHARINDEX('@', @email) - 1);
        DECLARE @username NVARCHAR(50) = @base_un;
        DECLARE @suffix INT = 0;
        
        -- Xử lý trùng username
        WHILE EXISTS (SELECT 1 FROM dbo.[User] WHERE Username = @username)
        BEGIN
            SET @suffix = @suffix + 1;
            SET @username = LEFT(@base_un, 45) + CAST(@suffix AS NVARCHAR(5)); 
        END

        -- 4) Lưu user vào DB
        -- Sử dụng cột Password (thay vì Password_hash gây lỗi)
        INSERT INTO dbo.[User] (Username, Email, Password, First_Name, Last_Name, Role)
        VALUES (@username, @email, @password, @firstName, @lastName, N'Customer');

        DECLARE @newUserID INT = SCOPE_IDENTITY();

        -- 5) Thêm số điện thoại nếu có
        IF @phone IS NOT NULL AND LTRIM(RTRIM(@phone)) <> ''
            INSERT INTO dbo.Phone_number (User_ID, Phone_no) VALUES (@newUserID, @phone);

        -- 6) Tạo Customer (Khởi tạo điểm tích lũy)
        INSERT INTO dbo.Customer (User_ID, Loyalty_points, Register_date)
        VALUES (@newUserID, 0, GETDATE());

        -- 7) Trả về thông tin user vừa tạo
        SELECT 
            u.User_ID,
            u.Username,
            u.Email,
            u.Role,
            u.First_Name,
            u.Last_Name,
            c.Customer_ID
        FROM dbo.[User] u
        JOIN dbo.Customer c ON u.User_ID = c.User_ID
        WHERE u.User_ID = @newUserID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO