USE BrewAndBite;
GO

-- 1. SP Update Profile (Tên, SĐT)
CREATE OR ALTER PROCEDURE dbo.sp_Update_UserProfile
    @user_id INT,
    @first_name NVARCHAR(80),
    @last_name NVARCHAR(80),
    @phone NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    -- Cập nhật bảng User
    UPDATE dbo.[User]
    SET First_Name = @first_name, Last_Name = @last_name
    WHERE User_ID = @user_id;

    -- Cập nhật bảng Phone (Xóa cũ thêm mới hoặc update)
    -- Đơn giản nhất là Update nếu đã có, Insert nếu chưa
    IF EXISTS (SELECT 1 FROM dbo.Phone_number WHERE User_ID = @user_id)
        UPDATE dbo.Phone_number SET Phone_no_User = @phone WHERE User_ID = @user_id;
    ELSE
        INSERT INTO dbo.Phone_number(User_ID, Phone_no_User) VALUES (@user_id, @phone);
    
    COMMIT TRANSACTION;
END;
GO

-- 2. SP Thêm địa chỉ mới cho User
CREATE OR ALTER PROCEDURE dbo.sp_Add_UserAddress
    @user_id INT,
    @house_number NVARCHAR(50),
    @street_name NVARCHAR(150),
    @region_id INT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Insert Address
    INSERT INTO dbo.Address(Region_ID, House_number, Street_name)
    VALUES (@region_id, @house_number, @street_name);
    
    DECLARE @new_addr_id INT = SCOPE_IDENTITY();
    
    -- Link vào bảng Has (Customer - Address)
    INSERT INTO dbo.Has(Customer_ID, Has_Address) -- Lưu ý: Has_Address là Address_ID
    VALUES (@user_id, @new_addr_id);
    
    SELECT @new_addr_id AS new_address_id;
END;
GO

-- 3. SP Lấy danh sách địa chỉ của User
CREATE OR ALTER PROCEDURE dbo.sp_Get_UserAddresses
    @user_id INT
AS
BEGIN
    SELECT a.Address_ID, a.House_number, a.Street_name, r.Region_Name, r.District, r.City
    FROM dbo.Has h
    JOIN dbo.Address a ON h.Has_Address = a.Address_ID
    JOIN dbo.Region r ON a.Region_ID = r.Region_ID
    WHERE h.Customer_ID = @user_id;
END;
GO