USE BrewAndBite;
GO

-- 1. Xóa bảng AppUser thừa (nếu có) và các SP cũ
IF OBJECT_ID('dbo.AppUser', 'U') IS NOT NULL DROP TABLE dbo.AppUser;
IF OBJECT_ID('dbo.sp_User_Login', 'P') IS NOT NULL DROP PROC dbo.sp_User_Login;
IF OBJECT_ID('dbo.sp_User_Register', 'P') IS NOT NULL DROP PROC dbo.sp_User_Register;
GO

-- 2. Thủ tục Đăng nhập (Trỏ thẳng vào bảng Users)
CREATE OR ALTER PROCEDURE dbo.sp_User_Login
    @email NVARCHAR(150),
    @password NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra input
    IF @email IS NULL OR @password IS NULL
        THROW 51000, N'Email và mật khẩu không được để trống', 1;

    -- Hash mật khẩu (Giả lập logic hash đơn giản cho bài tập, thực tế nên dùng Salt)
    -- Lưu ý: Cần đảm bảo logic hash này khớp với lúc tạo dữ liệu mẫu
    DECLARE @input_hash NVARCHAR(255) = CONVERT(NVARCHAR(255), HASHBYTES('SHA2_256', @password), 2);

    -- Tìm user trong bảng Users
    -- Lưu ý: Bài mẫu dùng hash đơn giản, nếu bạn nhập liệu tay trong sampleDate dạng text thường 
    -- thì sửa dòng dưới thành: password_hash = @password
    SELECT 
        u.user_id,
        u.username,
        u.email,
        u.role, -- QUAN TRỌNG: Trả về role để frontend xử lý
        u.first_name,
        u.last_name,
        c.customer_id, -- Lấy kèm ID khách hàng nếu có
        sp.role_in_store -- Role cụ thể: manager, staff,...
    FROM dbo.Users u
    LEFT JOIN dbo.Customer c ON u.user_id = c.user_id
    LEFT JOIN dbo.Store_Personnel sp ON u.user_id = sp.user_id
    WHERE u.email = @email 
    -- AND u.password_hash = @input_hash; -- Mở dòng này nếu dùng hash thật
      AND u.password_hash = @password; -- Dùng dòng này nếu dữ liệu mẫu là text thường
END;
GO

-- 3. Thủ tục Đăng ký (Tạo User -> Tạo Customer)
CREATE PROCEDURE dbo.sp_User_Register
    @full_name NVARCHAR(150),
    @email NVARCHAR(150),
    @password NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON; -- Tự động rollback nếu có lỗi

    BEGIN TRANSACTION;
    
    BEGIN TRY
        -- 1. Validate
        IF EXISTS (SELECT 1 FROM dbo.Users WHERE email = @email)
            THROW 51001, N'Email đã được sử dụng.', 1;

        -- 2. Tách tên (Giả sử full_name: "Nguyen Van A")
        DECLARE @firstName NVARCHAR(80) = @full_name;
        DECLARE @lastName NVARCHAR(80) = '';
        
        -- Logic tách tên đơn giản
        IF CHARINDEX(' ', @full_name) > 0
        BEGIN
            SET @firstName = SUBSTRING(@full_name, 1, CHARINDEX(' ', @full_name) - 1);
            SET @lastName = SUBSTRING(@full_name, CHARINDEX(' ', @full_name) + 1, LEN(@full_name));
        END

        -- 3. Tạo Username từ email (lấy phần trước @)
        DECLARE @username NVARCHAR(50) = SUBSTRING(@email, 1, CHARINDEX('@', @email) - 1);
        -- Xử lý trùng username đơn giản (thêm số ngẫu nhiên nếu cần, ở đây giả sử không trùng)

        -- 4. Insert vào Users (Mặc định role là customer)
        -- Hash mật khẩu
        DECLARE @hash NVARCHAR(255) = @password; -- Lưu text thường cho dễ test (hoặc dùng HASHBYTES như trên)

        INSERT INTO dbo.Users (username, email, password_hash, first_name, last_name, role)
        VALUES (@username, @email, @hash, @firstName, @lastName, 'customer');

        DECLARE @newUserID INT = SCOPE_IDENTITY();

        -- 5. Insert vào Customer (Tạo hồ sơ khách hàng)
        INSERT INTO dbo.Customer (user_id, loyalty_points, register_date)
        VALUES (@newUserID, 0, GETDATE());

        -- 6. Trả về thông tin
        SELECT 
            u.user_id,
            u.username,
            u.email,
            u.role,
            u.first_name,
            u.last_name,
            c.customer_id
        FROM dbo.Users u
        JOIN dbo.Customer c ON u.user_id = c.user_id
        WHERE u.user_id = @newUserID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO