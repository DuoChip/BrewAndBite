-- =============================================
-- File: 10_procedures_voucher.sql
-- Mô tả: Stored procedures để áp dụng mã giảm giá (voucher) cho đơn hàng
-- =============================================

USE BrewAndBite;
GO

-- =============================================
-- SP_ApplyVoucher - Áp dụng voucher cho đơn hàng
-- =============================================
IF OBJECT_ID('dbo.sp_ApplyVoucher', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_ApplyVoucher;
GO

CREATE PROCEDURE dbo.sp_ApplyVoucher
    @order_id INT,
    @voucher_code NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Validation: order_id phải hợp lệ
    IF @order_id IS NULL OR @order_id <= 0
    BEGIN
        THROW 52000, 'Voucher error: order_id không hợp lệ.', 1;
    END
    
    -- Validation: voucher_code không được rỗng
    IF @voucher_code IS NULL OR LTRIM(RTRIM(@voucher_code)) = ''
    BEGIN
        THROW 52001, 'Voucher error: Mã voucher không được để trống.', 1;
    END
    
    -- Kiểm tra đơn hàng có tồn tại không
    IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE order_id = @order_id)
    BEGIN
        THROW 52002, 'Voucher error: Đơn hàng không tồn tại.', 1;
    END
    
    -- Tìm voucher theo mã (name)
    DECLARE @voucher_id INT;
    DECLARE @discount_rate DECIMAL(5,2);
    DECLARE @validity_start DATE;
    DECLARE @validity_end DATE;
    
    SELECT 
        @voucher_id = voucher_id,
        @discount_rate = discount_rate,
        @validity_start = validity_start,
        @validity_end = validity_end
    FROM dbo.Voucher
    WHERE UPPER(LTRIM(RTRIM(name))) = UPPER(LTRIM(RTRIM(@voucher_code)));
    
    -- Kiểm tra voucher có tồn tại không
    IF @voucher_id IS NULL
    BEGIN
        THROW 52003, 'Voucher error: Mã voucher không tồn tại.', 1;
    END
    
    -- Kiểm tra voucher còn hiệu lực không (nếu có ngày)
    IF @validity_start IS NOT NULL AND @validity_end IS NOT NULL
    BEGIN
        DECLARE @today DATE = CAST(GETDATE() AS DATE);
        
        IF @today < @validity_start
        BEGIN
            THROW 52004, 'Voucher error: Mã voucher chưa có hiệu lực.', 1;
        END
        
        IF @today > @validity_end
        BEGIN
            THROW 52005, 'Voucher error: Mã voucher đã hết hạn.', 1;
        END
    END
    
    -- Kiểm tra đơn hàng đã có voucher chưa
    DECLARE @current_voucher_id INT;
    SELECT @current_voucher_id = voucher_id FROM dbo.Orders WHERE order_id = @order_id;
    
    IF @current_voucher_id IS NOT NULL
    BEGIN
        THROW 52006, 'Voucher error: Đơn hàng đã có mã giảm giá. Vui lòng xóa mã cũ trước khi áp dụng mã mới.', 1;
    END
    
    -- Áp dụng voucher
    UPDATE dbo.Orders
    SET voucher_id = @voucher_id
    WHERE order_id = @order_id;
    
    -- Trả về thông tin voucher đã áp dụng
    SELECT 
        @voucher_id AS voucher_id,
        @voucher_code AS voucher_code,
        @discount_rate AS discount_rate,
        'Voucher đã được áp dụng thành công' AS message;
END;
GO

-- =============================================
-- SP_RemoveVoucher - Xóa voucher khỏi đơn hàng
-- =============================================
IF OBJECT_ID('dbo.sp_RemoveVoucher', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_RemoveVoucher;
GO

CREATE PROCEDURE dbo.sp_RemoveVoucher
    @order_id INT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Validation: order_id phải hợp lệ
    IF @order_id IS NULL OR @order_id <= 0
    BEGIN
        THROW 52010, 'Voucher error: order_id không hợp lệ.', 1;
    END
    
    -- Kiểm tra đơn hàng có tồn tại không
    IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE order_id = @order_id)
    BEGIN
        THROW 52011, 'Voucher error: Đơn hàng không tồn tại.', 1;
    END
    
    -- Xóa voucher
    UPDATE dbo.Orders
    SET voucher_id = NULL
    WHERE order_id = @order_id;
    
    SELECT 'Voucher đã được xóa khỏi đơn hàng' AS message;
END;
GO

-- =============================================
-- SP_GetVoucherInfo - Lấy thông tin voucher
-- =============================================
IF OBJECT_ID('dbo.sp_GetVoucherInfo', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_GetVoucherInfo;
GO

CREATE PROCEDURE dbo.sp_GetVoucherInfo
    @voucher_code NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Validation: voucher_code không được rỗng
    IF @voucher_code IS NULL OR LTRIM(RTRIM(@voucher_code)) = ''
    BEGIN
        THROW 52020, 'Voucher error: Mã voucher không được để trống.', 1;
    END
    
    -- Lấy thông tin voucher
    SELECT 
        voucher_id,
        name AS voucher_code,
        discount_rate,
        condition_text,
        validity_start,
        validity_end,
        CASE 
            WHEN validity_start IS NOT NULL AND validity_end IS NOT NULL THEN
                CASE 
                    WHEN CAST(GETDATE() AS DATE) < validity_start THEN 'Chưa có hiệu lực'
                    WHEN CAST(GETDATE() AS DATE) > validity_end THEN 'Đã hết hạn'
                    ELSE 'Còn hiệu lực'
                END
            ELSE 'Còn hiệu lực'
        END AS status
    FROM dbo.Voucher
    WHERE UPPER(LTRIM(RTRIM(name))) = UPPER(LTRIM(RTRIM(@voucher_code)));
    
    -- Kiểm tra voucher có tồn tại không
    IF @@ROWCOUNT = 0
    BEGIN
        THROW 52021, 'Voucher error: Mã voucher không tồn tại.', 1;
    END
END;
GO

PRINT 'Đã tạo thành công 3 stored procedures: sp_ApplyVoucher, sp_RemoveVoucher, sp_GetVoucherInfo';
GO

