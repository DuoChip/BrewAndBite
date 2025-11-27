-- =============================================
-- File: 10_procedures_voucher.sql
-- Mô t?: Stored procedures ?? áp d?ng mã gi?m giá (voucher) cho ??n hàng
-- =============================================

USE BrewAndBite;
GO

-- =============================================
-- SP_ApplyVoucher - Áp d?ng voucher cho ??n hàng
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
    
    -- Validation: order_id ph?i h?p l?
    IF @order_id IS NULL OR @order_id <= 0
    BEGIN
        THROW 52000, 'Voucher error: order_id không h?p l?.', 1;
    END
    
    -- Validation: voucher_code không ???c r?ng
    IF @voucher_code IS NULL OR LTRIM(RTRIM(@voucher_code)) = ''
    BEGIN
        THROW 52001, 'Voucher error: Mã voucher không ???c ?? tr?ng.', 1;
    END
    
    -- Ki?m tra ??n hàng có t?n t?i không
    IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE order_id = @order_id)
    BEGIN
        THROW 52002, 'Voucher error: ??n hàng không t?n t?i.', 1;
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
    WHERE name = LTRIM(RTRIM(@voucher_code));
    
    -- Ki?m tra voucher có t?n t?i không
    IF @voucher_id IS NULL
    BEGIN
        THROW 52003, 'Voucher error: Mã voucher không t?n t?i.', 1;
    END
    
    -- Ki?m tra voucher còn hi?u l?c không (n?u có ngày)
    IF @validity_start IS NOT NULL AND @validity_end IS NOT NULL
    BEGIN
        DECLARE @today DATE = CAST(GETDATE() AS DATE);
        
        IF @today < @validity_start
        BEGIN
            THROW 52004, 'Voucher error: Mã voucher ch?a có hi?u l?c.', 1;
        END
        
        IF @today > @validity_end
        BEGIN
            THROW 52005, 'Voucher error: Mã voucher ?ã h?t h?n.', 1;
        END
    END
    
    -- Ki?m tra ??n hàng ?ã có voucher ch?a
    DECLARE @current_voucher_id INT;
    SELECT @current_voucher_id = voucher_id FROM dbo.Orders WHERE order_id = @order_id;
    
    IF @current_voucher_id IS NOT NULL
    BEGIN
        THROW 52006, 'Voucher error: ??n hàng ?ã có mã gi?m giá. Vui lòng xóa mã c? tr??c khi áp d?ng mã m?i.', 1;
    END
    
    -- Áp d?ng voucher
    UPDATE dbo.Orders
    SET voucher_id = @voucher_id
    WHERE order_id = @order_id;
    
    -- Tr? v? thông tin voucher ?ã áp d?ng
    SELECT 
        @voucher_id AS voucher_id,
        @voucher_code AS voucher_code,
        @discount_rate AS discount_rate,
        'Voucher ?ã ???c áp d?ng thành công' AS message;
END;
GO

-- =============================================
-- SP_RemoveVoucher - Xóa voucher kh?i ??n hàng
-- =============================================
IF OBJECT_ID('dbo.sp_RemoveVoucher', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_RemoveVoucher;
GO

CREATE PROCEDURE dbo.sp_RemoveVoucher
    @order_id INT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Validation: order_id ph?i h?p l?
    IF @order_id IS NULL OR @order_id <= 0
    BEGIN
        THROW 52010, 'Voucher error: order_id không h?p l?.', 1;
    END
    
    -- Ki?m tra ??n hàng có t?n t?i không
    IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE order_id = @order_id)
    BEGIN
        THROW 52011, 'Voucher error: ??n hàng không t?n t?i.', 1;
    END
    
    -- Xóa voucher
    UPDATE dbo.Orders
    SET voucher_id = NULL
    WHERE order_id = @order_id;
    
    SELECT 'Voucher ?ã ???c xóa kh?i ??n hàng' AS message;
END;
GO

-- =============================================
-- SP_GetVoucherInfo - L?y thông tin voucher
-- =============================================
IF OBJECT_ID('dbo.sp_GetVoucherInfo', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_GetVoucherInfo;
GO

CREATE PROCEDURE dbo.sp_GetVoucherInfo
    @voucher_code NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Validation: voucher_code không ???c r?ng
    IF @voucher_code IS NULL OR LTRIM(RTRIM(@voucher_code)) = ''
    BEGIN
        THROW 52020, 'Voucher error: Mã voucher không ???c ?? tr?ng.', 1;
    END
    
    -- L?y thông tin voucher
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
                    WHEN CAST(GETDATE() AS DATE) < validity_start THEN 'Ch?a có hi?u l?c'
                    WHEN CAST(GETDATE() AS DATE) > validity_end THEN '?ã h?t h?n'
                    ELSE 'Còn hi?u l?c'
                END
            ELSE 'Còn hi?u l?c'
        END AS status
    FROM dbo.Voucher
    WHERE name = LTRIM(RTRIM(@voucher_code));
    
    -- Ki?m tra voucher có t?n t?i không
    IF @@ROWCOUNT = 0
    BEGIN
        THROW 52021, 'Voucher error: Mã voucher không t?n t?i.', 1;
    END
END;
GO

PRINT '?ã t?o thành công 3 stored procedures: sp_ApplyVoucher, sp_RemoveVoucher, sp_GetVoucherInfo';
GO

