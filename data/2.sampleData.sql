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
    INSERT INTO dbo.Region (City, District, Ward) VALUES 
    -- QUẬN 1
    (N'Hồ Chí Minh', N'Quận 1', N'Phường Bến Nghé'), (N'Hồ Chí Minh', N'Quận 1', N'Phường Bến Thành'), 
    (N'Hồ Chí Minh', N'Quận 1', N'Phường Cô Giang'), (N'Hồ Chí Minh', N'Quận 1', N'Phường Cầu Kho'), 
    (N'Hồ Chí Minh', N'Quận 1', N'Phường Cầu Ông Lãnh'), (N'Hồ Chí Minh', N'Quận 1', N'Phường Đa Kao'), 
    (N'Hồ Chí Minh', N'Quận 1', N'Phường Nguyễn Cư Trinh'), (N'Hồ Chí Minh', N'Quận 1', N'Phường Nguyễn Thái Bình'), 
    (N'Hồ Chí Minh', N'Quận 1', N'Phường Phạm Ngũ Lão'), (N'Hồ Chí Minh', N'Quận 1', N'Phường Tân Định'),

    -- QUẬN 3
    (N'Hồ Chí Minh', N'Quận 3', N'Phường 1'), (N'Hồ Chí Minh', N'Quận 3', N'Phường 2'),
    (N'Hồ Chí Minh', N'Quận 3', N'Phường 3'), (N'Hồ Chí Minh', N'Quận 3', N'Phường 4'),
    (N'Hồ Chí Minh', N'Quận 3', N'Phường 5'), (N'Hồ Chí Minh', N'Quận 3', N'Phường 9'),
    (N'Hồ Chí Minh', N'Quận 3', N'Phường 10'), (N'Hồ Chí Minh', N'Quận 3', N'Phường 11'),
    (N'Hồ Chí Minh', N'Quận 3', N'Phường 12'), (N'Hồ Chí Minh', N'Quận 3', N'Phường 13'),
    (N'Hồ Chí Minh', N'Quận 3', N'Phường 14'), (N'Hồ Chí Minh', N'Quận 3', N'Phường Võ Thị Sáu'),

    -- QUẬN 4
    (N'Hồ Chí Minh', N'Quận 4', N'Phường 1'), (N'Hồ Chí Minh', N'Quận 4', N'Phường 2'),
    (N'Hồ Chí Minh', N'Quận 4', N'Phường 3'), (N'Hồ Chí Minh', N'Quận 4', N'Phường 4'),
    (N'Hồ Chí Minh', N'Quận 4', N'Phường 6'), (N'Hồ Chí Minh', N'Quận 4', N'Phường 8'),
    (N'Hồ Chí Minh', N'Quận 4', N'Phường 9'), (N'Hồ Chí Minh', N'Quận 4', N'Phường 10'),
    (N'Hồ Chí Minh', N'Quận 4', N'Phường 13'), (N'Hồ Chí Minh', N'Quận 4', N'Phường 14'),
    (N'Hồ Chí Minh', N'Quận 4', N'Phường 15'), (N'Hồ Chí Minh', N'Quận 4', N'Phường 16'),
    (N'Hồ Chí Minh', N'Quận 4', N'Phường 18'),

    -- QUẬN 5
    (N'Hồ Chí Minh', N'Quận 5', N'Phường 1'), (N'Hồ Chí Minh', N'Quận 5', N'Phường 2'),
    (N'Hồ Chí Minh', N'Quận 5', N'Phường 3'), (N'Hồ Chí Minh', N'Quận 5', N'Phường 4'),
    (N'Hồ Chí Minh', N'Quận 5', N'Phường 5'), (N'Hồ Chí Minh', N'Quận 5', N'Phường 6'),
    (N'Hồ Chí Minh', N'Quận 5', N'Phường 7'), (N'Hồ Chí Minh', N'Quận 5', N'Phường 8'),
    (N'Hồ Chí Minh', N'Quận 5', N'Phường 9'), (N'Hồ Chí Minh', N'Quận 5', N'Phường 10'),
    (N'Hồ Chí Minh', N'Quận 5', N'Phường 11'), (N'Hồ Chí Minh', N'Quận 5', N'Phường 12'),
    (N'Hồ Chí Minh', N'Quận 5', N'Phường 13'), (N'Hồ Chí Minh', N'Quận 5', N'Phường 14'),

    -- QUẬN 6
    (N'Hồ Chí Minh', N'Quận 6', N'Phường 1'), (N'Hồ Chí Minh', N'Quận 6', N'Phường 2'),
    (N'Hồ Chí Minh', N'Quận 6', N'Phường 3'), (N'Hồ Chí Minh', N'Quận 6', N'Phường 4'),
    (N'Hồ Chí Minh', N'Quận 6', N'Phường 5'), (N'Hồ Chí Minh', N'Quận 6', N'Phường 6'),
    (N'Hồ Chí Minh', N'Quận 6', N'Phường 7'), (N'Hồ Chí Minh', N'Quận 6', N'Phường 8'),
    (N'Hồ Chí Minh', N'Quận 6', N'Phường 9'), (N'Hồ Chí Minh', N'Quận 6', N'Phường 10'),
    (N'Hồ Chí Minh', N'Quận 6', N'Phường 11'), (N'Hồ Chí Minh', N'Quận 6', N'Phường 12'),
    (N'Hồ Chí Minh', N'Quận 6', N'Phường 13'), (N'Hồ Chí Minh', N'Quận 6', N'Phường 14'),

    -- QUẬN 7
    (N'Hồ Chí Minh', N'Quận 7', N'Phường Bình Thuận'), (N'Hồ Chí Minh', N'Quận 7', N'Phường Phú Mỹ'),
    (N'Hồ Chí Minh', N'Quận 7', N'Phường Phú Thuận'), (N'Hồ Chí Minh', N'Quận 7', N'Phường Tân Hưng'),
    (N'Hồ Chí Minh', N'Quận 7', N'Phường Tân Kiểng'), (N'Hồ Chí Minh', N'Quận 7', N'Phường Tân Phong'),
    (N'Hồ Chí Minh', N'Quận 7', N'Phường Tân Phú'), (N'Hồ Chí Minh', N'Quận 7', N'Phường Tân Quy'),
    (N'Hồ Chí Minh', N'Quận 7', N'Phường Tân Thuận Đông'), (N'Hồ Chí Minh', N'Quận 7', N'Phường Tân Thuận Tây'),

    -- QUẬN 8
    (N'Hồ Chí Minh', N'Quận 8', N'Phường 1'), (N'Hồ Chí Minh', N'Quận 8', N'Phường 2'),
    (N'Hồ Chí Minh', N'Quận 8', N'Phường 3'), (N'Hồ Chí Minh', N'Quận 8', N'Phường 4'),
    (N'Hồ Chí Minh', N'Quận 8', N'Phường 5'), (N'Hồ Chí Minh', N'Quận 8', N'Phường 6'),
    (N'Hồ Chí Minh', N'Quận 8', N'Phường 7'), (N'Hồ Chí Minh', N'Quận 8', N'Phường 8'),
    (N'Hồ Chí Minh', N'Quận 8', N'Phường 9'), (N'Hồ Chí Minh', N'Quận 8', N'Phường 10'),
    (N'Hồ Chí Minh', N'Quận 8', N'Phường 11'), (N'Hồ Chí Minh', N'Quận 8', N'Phường 12'),
    (N'Hồ Chí Minh', N'Quận 8', N'Phường 13'), (N'Hồ Chí Minh', N'Quận 8', N'Phường 14'),
    (N'Hồ Chí Minh', N'Quận 8', N'Phường 15'), (N'Hồ Chí Minh', N'Quận 8', N'Phường 16'),

    -- QUẬN 10
    (N'Hồ Chí Minh', N'Quận 10', N'Phường 1'), (N'Hồ Chí Minh', N'Quận 10', N'Phường 2'),
    (N'Hồ Chí Minh', N'Quận 10', N'Phường 4'), (N'Hồ Chí Minh', N'Quận 10', N'Phường 5'),
    (N'Hồ Chí Minh', N'Quận 10', N'Phường 6'), (N'Hồ Chí Minh', N'Quận 10', N'Phường 7'),
    (N'Hồ Chí Minh', N'Quận 10', N'Phường 8'), (N'Hồ Chí Minh', N'Quận 10', N'Phường 9'),
    (N'Hồ Chí Minh', N'Quận 10', N'Phường 10'), (N'Hồ Chí Minh', N'Quận 10', N'Phường 11'),
    (N'Hồ Chí Minh', N'Quận 10', N'Phường 12'), (N'Hồ Chí Minh', N'Quận 10', N'Phường 13'),
    (N'Hồ Chí Minh', N'Quận 10', N'Phường 14'), (N'Hồ Chí Minh', N'Quận 10', N'Phường 15'),

    -- QUẬN 11
    (N'Hồ Chí Minh', N'Quận 11', N'Phường 1'), (N'Hồ Chí Minh', N'Quận 11', N'Phường 2'),
    (N'Hồ Chí Minh', N'Quận 11', N'Phường 3'), (N'Hồ Chí Minh', N'Quận 11', N'Phường 4'),
    (N'Hồ Chí Minh', N'Quận 11', N'Phường 5'), (N'Hồ Chí Minh', N'Quận 11', N'Phường 6'),
    (N'Hồ Chí Minh', N'Quận 11', N'Phường 7'), (N'Hồ Chí Minh', N'Quận 11', N'Phường 8'),
    (N'Hồ Chí Minh', N'Quận 11', N'Phường 9'), (N'Hồ Chí Minh', N'Quận 11', N'Phường 10'),
    (N'Hồ Chí Minh', N'Quận 11', N'Phường 11'), (N'Hồ Chí Minh', N'Quận 11', N'Phường 12'),
    (N'Hồ Chí Minh', N'Quận 11', N'Phường 13'), (N'Hồ Chí Minh', N'Quận 11', N'Phường 14'),
    (N'Hồ Chí Minh', N'Quận 11', N'Phường 15'), (N'Hồ Chí Minh', N'Quận 11', N'Phường 16'),

    -- QUẬN 12
    (N'Hồ Chí Minh', N'Quận 12', N'Phường An Phú Đông'), (N'Hồ Chí Minh', N'Quận 12', N'Phường Đông Hưng Thuận'),
    (N'Hồ Chí Minh', N'Quận 12', N'Phường Hiệp Thành'), (N'Hồ Chí Minh', N'Quận 12', N'Phường Tân Chánh Hiệp'),
    (N'Hồ Chí Minh', N'Quận 12', N'Phường Tân Hưng Thuận'), (N'Hồ Chí Minh', N'Quận 12', N'Phường Tân Thới Hiệp'),
    (N'Hồ Chí Minh', N'Quận 12', N'Phường Tân Thới Nhất'), (N'Hồ Chí Minh', N'Quận 12', N'Phường Thạnh Lộc'),
    (N'Hồ Chí Minh', N'Quận 12', N'Phường Thạnh Xuân'), (N'Hồ Chí Minh', N'Quận 12', N'Phường Thới An'),
    (N'Hồ Chí Minh', N'Quận 12', N'Phường Trung Mỹ Tây'),

    -- QUẬN PHÚ NHUẬN
    (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 1'), (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 2'),
    (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 3'), (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 4'),
    (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 5'), (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 7'),
    (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 8'), (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 9'),
    (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 10'), (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 11'),
    (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 13'), (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 15'),
    (N'Hồ Chí Minh', N'Quận Phú Nhuận', N'Phường 17'),

    -- QUẬN BÌNH THẠNH
    (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 1'), (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 2'),
    (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 3'), (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 5'),
    (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 6'), (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 7'),
    (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 11'), (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 12'),
    (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 13'), (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 14'),
    (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 15'), (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 17'),
    (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 19'), (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 21'),
    (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 22'), (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 24'),
    (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 25'), (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 26'),
    (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 27'), (N'Hồ Chí Minh', N'Quận Bình Thạnh', N'Phường 28'),

    -- QUẬN GÒ VẤP
    (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 1'), (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 3'),
    (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 4'), (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 5'),
    (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 6'), (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 7'),
    (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 8'), (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 9'),
    (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 10'), (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 11'),
    (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 12'), (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 13'),
    (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 14'), (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 15'),
    (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 16'), (N'Hồ Chí Minh', N'Quận Gò Vấp', N'Phường 17'),

    -- QUẬN TÂN BÌNH
    (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 1'), (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 2'),
    (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 3'), (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 4'),
    (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 5'), (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 6'),
    (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 7'), (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 8'),
    (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 9'), (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 10'),
    (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 11'), (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 12'),
    (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 13'), (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 14'),
    (N'Hồ Chí Minh', N'Quận Tân Bình', N'Phường 15'),

    -- QUẬN TÂN PHÚ
    (N'Hồ Chí Minh', N'Quận Tân Phú', N'Phường Hiệp Tân'), (N'Hồ Chí Minh', N'Quận Tân Phú', N'Phường Hòa Thạnh'),
    (N'Hồ Chí Minh', N'Quận Tân Phú', N'Phường Phú Thạnh'), (N'Hồ Chí Minh', N'Quận Tân Phú', N'Phường Phú Thọ Hòa'),
    (N'Hồ Chí Minh', N'Quận Tân Phú', N'Phường Phú Trung'), (N'Hồ Chí Minh', N'Quận Tân Phú', N'Phường Sơn Kỳ'),
    (N'Hồ Chí Minh', N'Quận Tân Phú', N'Phường Tân Quý'), (N'Hồ Chí Minh', N'Quận Tân Phú', N'Phường Tân Sơn Nhì'),
    (N'Hồ Chí Minh', N'Quận Tân Phú', N'Phường Tân Thành'), (N'Hồ Chí Minh', N'Quận Tân Phú', N'Phường Tân Thới Hòa'),
    (N'Hồ Chí Minh', N'Quận Tân Phú', N'Phường Tây Thạnh'),

    -- QUẬN BÌNH TÂN
    (N'Hồ Chí Minh', N'Quận Bình Tân', N'Phường An Lạc'), (N'Hồ Chí Minh', N'Quận Bình Tân', N'Phường An Lạc A'),
    (N'Hồ Chí Minh', N'Quận Bình Tân', N'Phường Bình Hưng Hòa'), (N'Hồ Chí Minh', N'Quận Bình Tân', N'Phường Bình Hưng Hòa A'),
    (N'Hồ Chí Minh', N'Quận Bình Tân', N'Phường Bình Hưng Hòa B'), (N'Hồ Chí Minh', N'Quận Bình Tân', N'Phường Bình Trị Đông'),
    (N'Hồ Chí Minh', N'Quận Bình Tân', N'Phường Bình Trị Đông A'), (N'Hồ Chí Minh', N'Quận Bình Tân', N'Phường Bình Trị Đông B'),
    (N'Hồ Chí Minh', N'Quận Bình Tân', N'Phường Tân Tạo'), (N'Hồ Chí Minh', N'Quận Bình Tân', N'Phường Tân Tạo A'),

    -- TP. THỦ ĐỨC
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường An Khánh'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường An Lợi Đông'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường An Phú'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Bình Chiểu'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Bình Thọ'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Bình Trưng Đông'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Bình Trưng Tây'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Cát Lái'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Hiệp Bình Chánh'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Hiệp Bình Phước'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Hiệp Phú'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Linh Chiểu'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Linh Đông'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Linh Tây'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Linh Trung'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Linh Xuân'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Long Bình'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Long Phước'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Long Thạnh Mỹ'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Long Trường'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Phú Hữu'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Phước Bình'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Phước Long A'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Phước Long B'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Tam Bình'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Tam Phú'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Tân Phú'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Tăng Nhơn Phú A'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Tăng Nhơn Phú B'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Thạnh Mỹ Lợi'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Thảo Điền'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Thủ Thiêm'),
    (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Trường Thạnh'), (N'Hồ Chí Minh', N'TP.Thủ Đức', N'Phường Trường Thọ'),

    -- CÁC HUYỆN NGOẠI THÀNH
    (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Thị trấn Tân Túc'), (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã An Phú Tây'),
    (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Bình Chánh'), (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Bình Hưng'),
    (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Bình Lợi'), (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Đa Phước'),
    (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Hưng Long'), (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Lê Minh Xuân'),
    (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Phạm Văn Hai'), (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Phong Phú'),
    (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Qui Đức'), (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Tân Kiên'),
    (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Tân Nhựt'), (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Tân Quý Tây'),
    (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Vĩnh Lộc A'), (N'Hồ Chí Minh', N'Huyện Bình Chánh', N'Xã Vĩnh Lộc B'),

    (N'Hồ Chí Minh', N'Huyện Cần Giờ', N'Thị trấn Cần Thạnh'), (N'Hồ Chí Minh', N'Huyện Cần Giờ', N'Xã An Thới Đông'),
    (N'Hồ Chí Minh', N'Huyện Cần Giờ', N'Xã Bình Khánh'), (N'Hồ Chí Minh', N'Huyện Cần Giờ', N'Xã Long Hòa'),
    (N'Hồ Chí Minh', N'Huyện Cần Giờ', N'Xã Lý Nhơn'), (N'Hồ Chí Minh', N'Huyện Cần Giờ', N'Xã Tam Thôn Hiệp'),
    (N'Hồ Chí Minh', N'Huyện Cần Giờ', N'Xã Thạnh An'),

    (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Thị trấn Củ Chi'), (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã An Nhơn Tây'),
    (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã An Phú'), (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Bình Mỹ'),
    (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Hòa Phú'), (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Nhuận Đức'),
    (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Phạm Văn Cội'), (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Phú Hòa Đông'),
    (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Phú Mỹ Hưng'), (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Phước Hiệp'),
    (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Phước Thạnh'), (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Phước Vĩnh An'),
    (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Tân An Hội'), (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Tân Phú Trung'),
    (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Tân Thạnh Đông'), (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Tân Thạnh Tây'),
    (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Tân Thông Hội'), (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Thái Mỹ'),
    (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Trung An'), (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Trung Lập Hạ'),
    (N'Hồ Chí Minh', N'Huyện Củ Chi', N'Xã Trung Lập Thượng'),

    (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Thị trấn Hóc Môn'), (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Xã Bà Điểm'),
    (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Xã Đông Thạnh'), (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Xã Nhị Bình'),
    (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Xã Tân Hiệp'), (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Xã Tân Thới Nhì'),
    (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Xã Tân Xuân'), (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Xã Thới Tam Thôn'),
    (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Xã Trung Chánh'), (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Xã Xuân Thới Đông'),
    (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Xã Xuân Thới Sơn'), (N'Hồ Chí Minh', N'Huyện Hóc Môn', N'Xã Xuân Thới Thượng'),

    (N'Hồ Chí Minh', N'Huyện Nhà Bè', N'Thị trấn Nhà Bè'), (N'Hồ Chí Minh', N'Huyện Nhà Bè', N'Xã Hiệp Phước'),
    (N'Hồ Chí Minh', N'Huyện Nhà Bè', N'Xã Long Thới'), (N'Hồ Chí Minh', N'Huyện Nhà Bè', N'Xã Nhơn Đức'),
    (N'Hồ Chí Minh', N'Huyện Nhà Bè', N'Xã Phú Xuân'), (N'Hồ Chí Minh', N'Huyện Nhà Bè', N'Xã Phước Kiển'),
    (N'Hồ Chí Minh', N'Huyện Nhà Bè', N'Xã Phước Lộc');

    -- Tự động cập nhật cột Region_Name cho tất cả các dòng
    UPDATE dbo.Region SET Region_Name = CONCAT(Ward, ', ', District);

    -- =============================================
    -- 4. Address
    -- =============================================
    -- Tạo bảng tạm để map địa chỉ
    DECLARE @SampleAddr TABLE (Email NVARCHAR(50), Street NVARCHAR(100), House NVARCHAR(50), Dist NVARCHAR(100), Ward NVARCHAR(100));

    INSERT INTO @SampleAddr VALUES
    -- Customer 1
    ('customer1@gmail.com', N'Lê Thánh Tôn', N'72', N'Quận 1', N'Phường Bến Nghé'),
    ('customer1@gmail.com', N'Đinh Tiên Hoàng', N'12B', N'Quận 1', N'Phường Đa Kao'),

    -- Customer 2
    ('customer2@gmail.com', N'Nguyễn Văn Linh', N'Căn hộ Vivo', N'Quận 7', N'Phường Tân Phong'),

    -- Customer 3
    ('customer3@gmail.com', N'Xuân Thủy', N'Biệt thự 88', N'TP.Thủ Đức', N'Phường Thảo Điền'),

    -- Customer 4
    ('customer4@gmail.com', N'Nguyễn Sơn', N'69', N'Quận Tân Phú', N'Phường Phú Thạnh'),
    
    -- Customer 5
    ('customer5@gmail.com', N'Tô Hiến Thành', N'220', N'Quận 10', N'Phường 15');

    -- Insert vào bảng Address
    -- (Sử dụng biến bảng để lưu ID vừa tạo nếu cần, hoặc join lại)
    INSERT INTO dbo.Address (Region_ID, House_number, Street_name)
    SELECT r.Region_ID, s.House, s.Street
    FROM @SampleAddr s
    JOIN dbo.Region r ON r.District = s.Dist AND r.Ward = s.Ward;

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
    VALUES (N'Cà phê', N'Hạt Arabica & Robusta'), (N'Trà', N'Lá trà tươi'), (N'Đồ ngọt', N'Bánh kẹo'), (N'Sinh tố', N'Trái cây tươi'), (N'Đá xay', N'Mát lạnh');

    INSERT INTO dbo.Product (Name, Description, Base_price, Status)
    VALUES
      (N'Cà phê đen đá',  N'Đậm đà hương vị Việt', 29000, N'Đang bán'),
      (N'Cà phê sữa',     N'Ngọt ngào sữa đặc',    35000, N'Đang bán'),
      (N'Trà đào cam sả', N'Thanh mát giải nhiệt', 45000, N'Đang bán'),
      (N'Trà sữa Olong nướng', N'Trà sữa thơm ngon', 45000, N'Đang bán'),
      (N'Bánh Croissant',      N'Bánh sừng trâu bơ Pháp', 30000, N'Đang bán'),
      (N'Sinh tố bơ',     N'Béo ngậy',             50000, N'Đang bán');

    -- Belong_to
    INSERT INTO dbo.Belong_to (Product_ID, Category_ID)
    SELECT p.Product_ID, c.Category_ID
    FROM dbo.Product p JOIN dbo.Category c ON 
    (p.Name LIKE N'%Cà phê%' AND c.Name = N'Cà phê') OR
    (p.Name LIKE N'%Trà sữa%' AND c.Name = N'Trà sữa') OR
    ((p.Name LIKE N'%Trà%' AND p.NAME NOT LIKE N'Trà sữa') AND c.Name = N'Trà') OR
    (p.Name LIKE N'%Sinh tố%' AND c.Name = N'Sinh tố') OR
    ((p.Name LIKE N'%Bánh%' OR p.Name LIKE N'%Kẹo%')  AND c.Name = N'Đồ ngọt');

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
    SELECT User_ID, 0, GETDATE() FROM dbo.[User];

    -- Shipper
    INSERT INTO dbo.Shipper (Shipper_ID, Plate_No, Address, Active_status)
    SELECT User_ID, N'59-S1 567.89', N'15 Đường số 10, Phường Bình Trưng Tây, TP.Thủ Đức', 1 
    FROM dbo.[User] WHERE Email = 'shipper1@brewandbite.com';

    INSERT INTO dbo.Shipper (Shipper_ID, Plate_No, Address, Active_status)
    SELECT User_ID, N'59-G2 999.99', N'78/5 Âu Dương Lân, Phường 3, Quận 8', 1 
    FROM dbo.[User] WHERE Email = 'shipper2@brewandbite.com';

    -- Store_Personnel
    -- Manager làm ở Q1
    INSERT INTO dbo.Store_Personnel (Store_Personnel_ID, Role, Address, Work_at_Branch_ID)
    SELECT User_ID, N'Manager', N'Căn hộ 12.05, Chung cư Horizon, 214 Trần Quang Khải,1', 
          (SELECT Branch_ID FROM dbo.Branch WHERE Name LIKE N'%Quận 1%')
    FROM dbo.[User] WHERE Email = 'manager@brewandbite.com';

    -- Staff 1 làm ở Q3
    INSERT INTO dbo.Store_Personnel (Store_Personnel_ID, Role, Address, Work_at_Branch_ID)
    SELECT User_ID, N'Staff', N'Hẻm 352 Lê Văn Sỹ, Phường 14, 2', 
          (SELECT Branch_ID FROM dbo.Branch WHERE Name LIKE N'%Quận 3%')
    FROM dbo.[User] WHERE Email = 'staff1@brewandbite.com';

    -- Staff 2 làm ở Thủ Đức
    INSERT INTO dbo.Store_Personnel (Store_Personnel_ID, Role, Address, Work_at_Branch_ID)
    SELECT User_ID, N'Staff', N'KTX Khu B, ĐHQG TP.HCM, 4', 
          (SELECT Branch_ID FROM dbo.Branch WHERE Name LIKE N'%Thủ Đức%')
    FROM dbo.[User] WHERE Email = 'staff2@brewandbite.com';

    -- Admin
    INSERT INTO dbo.Store_Personnel (Store_Personnel_ID, Role, Address, Work_at_Branch_ID)
    SELECT User_ID, N'Admin', N'36 Tạ Quang Bửu, Phường 5, Quận 8,1', 
          (SELECT Branch_ID FROM dbo.Branch WHERE Name LIKE N'%Quận 1%')
    FROM dbo.[User] WHERE Email = 'admin@brewandbite.com';

    -- =============================================
    -- 9. Has (Customer - Address) [NEW TABLE]
    -- =============================================
    -- Link Address vào Customer (Has)
    INSERT INTO dbo.Has (Customer_ID, Has_Address)
    SELECT c.Customer_ID, a.Address_ID
    FROM dbo.Customer c
    JOIN dbo.[User] u ON c.Customer_ID = u.User_ID
    JOIN @SampleAddr s ON u.Email = s.Email
    JOIN dbo.Address a ON a.House_number = s.House AND a.Street_name = s.Street
    -- Join thêm Region để đảm bảo chính xác (tránh trùng tên đường/số nhà ở quận khác)
    JOIN dbo.Region r ON a.Region_ID = r.Region_ID AND r.District = s.Dist AND r.Ward = s.Ward;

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
     DECLARE @CustID INT;
     DECLARE @AddrID INT;
 
     -- Tìm 1 khách hàng đã có địa chỉ trong bảng Has
     SELECT TOP 1 
        @CustID = h.Customer_ID, 
        @AddrID = h.Has_Address 
     FROM dbo.Has h;

     DECLARE @BranchID INT = (SELECT TOP 1 Branch_ID FROM dbo.Branch);
 
     -- Loop tạo 5 đơn
     DECLARE @i INT = 1;
     WHILE @i <= 5
     BEGIN
         -- 1. Tạo Đơn hàng (Ban đầu set Total_Amount = 0)
         INSERT INTO dbo.[Order] (Order_time, Note, Branch_ID, Status, Place_Customer_ID, Total_Amount)
         VALUES (GETDATE(), N'Đơn hàng mẫu số ' + CAST(@i AS NVARCHAR), @BranchID, N'đã đặt', @CustID, 0);
     
         DECLARE @OrderID INT = SCOPE_IDENTITY();
     
         -- 2. Thêm địa chỉ giao hàng
         INSERT INTO dbo.Delivered_to (Order_ID, Delivered_to_Address)
         VALUES (@OrderID, @AddrID);

         -- 3. Thêm món ăn (Random 2 món bất kỳ, số lượng 1)
         INSERT INTO dbo.Include (Order_ID, Product_ID, Quantity)
         SELECT TOP 2 @OrderID, Product_ID, 1 
         FROM dbo.Product 
         ORDER BY NEWID();

         -- 4. [QUAN TRỌNG] Tính toán và Cập nhật lại Tổng tiền ngay lập tức
         -- (Vì Trigger đang bị tắt khi nạp dữ liệu mẫu)
         UPDATE dbo.[Order]
         SET Total_Amount = (
            SELECT ISNULL(SUM(i.Quantity * p.Base_price), 0)
            FROM dbo.Include i
            JOIN dbo.Product p ON i.Product_ID = p.Product_ID
            WHERE i.Order_ID = @OrderID
         )
         WHERE Order_ID = @OrderID;

         -- 5. Thanh toán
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


