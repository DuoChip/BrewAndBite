-- 01_create_tables_checked.sql
IF DB_ID('BrewAndBite') IS NULL
BEGIN
    CREATE DATABASE BrewAndBite;
END;
GO
USE BrewAndBite;
GO

-- USERS
CREATE TABLE dbo.Users (
    user_id INT IDENTITY(1000,1) PRIMARY KEY,
    username NVARCHAR(50) NOT NULL UNIQUE,
    email NVARCHAR(150) NOT NULL UNIQUE,
    password_hash NVARCHAR(255) NOT NULL,
    first_name NVARCHAR(80) NOT NULL,
    last_name NVARCHAR(80) NULL,
    phone NVARCHAR(20) NULL UNIQUE,
    role NVARCHAR(30) NOT NULL,
    created_at DATETIME2 DEFAULT SYSUTCDATETIME(),
    CONSTRAINT CHK_Users_Role CHECK (role IN ('customer','shipper','store_personnel','admin')),
    CONSTRAINT CHK_Users_Email CHECK (email LIKE '%_@_%._%')
);
GO

CREATE UNIQUE NONCLUSTERED INDEX IX_Users_Phone_Filtered
ON dbo.Users(phone)
WHERE phone IS NOT NULL;
GO

-- REGION
CREATE TABLE dbo.Region (
    region_id INT IDENTITY(1,1) PRIMARY KEY,
    region_name NVARCHAR(120) NOT NULL,
    city NVARCHAR(100) NULL,
    district NVARCHAR(100) NULL,
    ward NVARCHAR(100) NULL
);
GO

-- ADDRESS
CREATE TABLE dbo.Address (
    address_id INT IDENTITY(10,1) PRIMARY KEY,
    region_id INT NOT NULL,
    house_number NVARCHAR(50) NULL,
    street_name NVARCHAR(150) NULL,
    CONSTRAINT FK_Address_Region FOREIGN KEY (region_id) REFERENCES dbo.Region(region_id)
);
GO

-- BRANCH
CREATE TABLE dbo.Branch (
    branch_id INT IDENTITY(100,1) PRIMARY KEY,
    name NVARCHAR(150) NOT NULL,
    phone NVARCHAR(20) NULL,
    working_time NVARCHAR(100) NULL,
    status NVARCHAR(20) NOT NULL DEFAULT 'open',
    address_id INT NULL,
    CONSTRAINT CHK_Branch_Status CHECK (status IN ('open','close','suspended')),
    CONSTRAINT FK_Branch_Address FOREIGN KEY (address_id) REFERENCES dbo.Address(address_id)
);
GO

-- CATEGORY
CREATE TABLE dbo.Category (
    category_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    description NVARCHAR(MAX) NULL
);
GO

-- PRODUCT
CREATE TABLE dbo.Product (
    product_id INT IDENTITY(200,1) PRIMARY KEY,
    name NVARCHAR(150) NOT NULL,
    description NVARCHAR(MAX) NULL,
    base_price DECIMAL(10,2) NOT NULL CONSTRAINT CHK_Product_BasePrice CHECK (base_price >= 0),
    status NVARCHAR(20) NOT NULL DEFAULT 'available',
    CONSTRAINT CHK_Product_Status CHECK (status IN ('available','out_of_stock','discontinued'))
);
GO

-- 1. Them cot luu tru ID nguoi sua
ALTER TABLE dbo.Product
ADD last_modified_by INT NULL;
GO

-- 2. Them khoa ngoai dam bao ID ton tai
ALTER TABLE dbo.Product
ADD CONSTRAINT FK_Product_User_Modified 
FOREIGN KEY (last_modified_by) REFERENCES dbo.Users(user_id);
GO

-- OFFER (stock per product per branch)
CREATE TABLE dbo.Offer (
    product_id INT NOT NULL,
    branch_id INT NOT NULL,
    stock_quantity INT NOT NULL CONSTRAINT CHK_Offer_Stock CHECK (stock_quantity >= 0),
    CONSTRAINT PK_Offer PRIMARY KEY (product_id, branch_id),
    CONSTRAINT FK_Offer_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id),
    CONSTRAINT FK_Offer_Branch FOREIGN KEY (branch_id) REFERENCES dbo.Branch(branch_id)
);
GO

-- VOUCHER
CREATE TABLE dbo.Voucher (
    voucher_id INT IDENTITY(500,1) PRIMARY KEY,
    name NVARCHAR(150) NULL,
    discount_rate DECIMAL(5,2) NOT NULL CONSTRAINT CHK_Voucher_Rate CHECK (discount_rate BETWEEN 0 AND 100),
    condition_text NVARCHAR(MAX) NULL,
    validity_start DATE NULL,
    validity_end DATE NULL,
    CONSTRAINT CHK_Voucher_Validity CHECK (
        validity_start IS NULL OR validity_end IS NULL OR validity_start <= validity_end
    )
);
GO

-- APPLYVOUCHER (mapping voucher -> branch)
CREATE TABLE dbo.ApplyVoucher (
    voucher_id INT NOT NULL,
    branch_id INT NOT NULL,
    CONSTRAINT PK_ApplyVoucher PRIMARY KEY (voucher_id, branch_id),
    CONSTRAINT FK_ApplyVoucher_Voucher FOREIGN KEY (voucher_id) REFERENCES dbo.Voucher(voucher_id),
    CONSTRAINT FK_ApplyVoucher_Branch FOREIGN KEY (branch_id) REFERENCES dbo.Branch(branch_id)
);
GO

-- CUSTOMER (extension)
CREATE TABLE dbo.Customer (
    customer_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL UNIQUE,
    loyalty_points INT NOT NULL DEFAULT 0 CHECK (loyalty_points >= 0),
    register_date DATE NOT NULL DEFAULT CONVERT(date, SYSUTCDATETIME()),
    CONSTRAINT FK_Customer_User FOREIGN KEY (user_id) REFERENCES dbo.Users(user_id)
);
GO

-- SHIPPER
CREATE TABLE dbo.Shipper (
    shipper_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL UNIQUE,
    plate_no NVARCHAR(20) NULL UNIQUE,
    active_status BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_Shipper_User FOREIGN KEY (user_id) REFERENCES dbo.Users(user_id)
);
GO

-- STORE_PERSONNEL
CREATE TABLE dbo.Store_Personnel (
    personnel_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT NOT NULL UNIQUE,
    role_in_store NVARCHAR(50) NULL,
    work_at_branch_id INT NULL,
    CONSTRAINT FK_StorePersonnel_User FOREIGN KEY (user_id) REFERENCES dbo.Users(user_id),
    CONSTRAINT FK_StorePersonnel_Branch FOREIGN KEY (work_at_branch_id) REFERENCES dbo.Branch(branch_id)
);
GO

-- ORDERS
CREATE TABLE dbo.Orders (
    order_id INT IDENTITY(9000,1) PRIMARY KEY,
    order_time DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    note NVARCHAR(MAX) NULL,
    customer_id INT NOT NULL,
    delivered_to_address_id INT NULL,
    total_base_price DECIMAL(12,2) NOT NULL DEFAULT 0.00, -- derived (update via trigger later)
    status NVARCHAR(30) NOT NULL DEFAULT 'placed',
    voucher_id INT NULL,
    CONSTRAINT FK_Orders_Customer FOREIGN KEY (customer_id) REFERENCES dbo.Customer(customer_id),
    CONSTRAINT FK_Orders_Address FOREIGN KEY (delivered_to_address_id) REFERENCES dbo.Address(address_id),
    CONSTRAINT FK_Orders_Voucher FOREIGN KEY (voucher_id) REFERENCES dbo.Voucher(voucher_id),
    CONSTRAINT CHK_Orders_Status CHECK (status IN ('placed','confirmed','preparing','delivering','completed','cancelled')),
    CONSTRAINT CHK_Orders_Total CHECK (total_base_price >= 0)
);
GO

-- ORDER_DETAIL
CREATE TABLE dbo.Order_Detail (
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    branch_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    CONSTRAINT PK_OrderDetail PRIMARY KEY (order_id, product_id, branch_id),
    CONSTRAINT FK_OrderDetail_Order FOREIGN KEY (order_id) REFERENCES dbo.Orders(order_id)
);
GO

-- composite FK to Offer
ALTER TABLE dbo.Order_Detail
ADD CONSTRAINT FK_OrderDetail_Offer FOREIGN KEY (product_id, branch_id)
REFERENCES dbo.Offer(product_id, branch_id);
GO

-- PAYMENT
CREATE TABLE dbo.Payment (
    payment_id INT IDENTITY(7000,1) PRIMARY KEY,
    order_id INT UNIQUE,
    method NVARCHAR(20) NOT NULL,
    status NVARCHAR(20) NOT NULL,
    charge_date DATETIME2 NULL,
    amount DECIMAL(12,2) NULL,
    CONSTRAINT FK_Payment_Order FOREIGN KEY (order_id) REFERENCES dbo.Orders(order_id),
    CONSTRAINT CHK_Payment_Method CHECK (method IN ('cash','card','e-wallet')),
    CONSTRAINT CHK_Payment_Status CHECK (status IN ('pending','success','failed','refunded')),
    CONSTRAINT CHK_Payment_Amount_NonNeg CHECK (amount IS NULL OR amount >= 0)
);
GO

-- DELIVERY_RECORD
CREATE TABLE dbo.Delivery_record (
    delivery_id INT IDENTITY(8000,1) PRIMARY KEY,
    order_id INT UNIQUE NOT NULL,
    start_time DATETIME2 NULL,
    delivered_time DATETIME2 NULL,
    status NVARCHAR(20) NOT NULL DEFAULT 'pending',
    note NVARCHAR(MAX) NULL,
    deliver_shipper_id INT NULL,
    CONSTRAINT FK_Delivery_Order FOREIGN KEY (order_id) REFERENCES dbo.Orders(order_id),
    CONSTRAINT FK_Delivery_Shipper FOREIGN KEY (deliver_shipper_id) REFERENCES dbo.Shipper(shipper_id),
    CONSTRAINT CHK_Delivery_Status CHECK (status IN ('pending','in_transit','delivered','cancelled')),
    CONSTRAINT CHK_Delivery_Time CHECK (delivered_time IS NULL OR start_time IS NULL OR delivered_time >= start_time)
);
GO

-- REVIEW
CREATE TABLE dbo.Review (
    review_id INT IDENTITY(1,1) PRIMARY KEY,
    customer_id INT NOT NULL,
    product_id INT NOT NULL,
    content NVARCHAR(MAX) NULL,
    rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_date DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_Review_Customer FOREIGN KEY (customer_id) REFERENCES dbo.Customer(customer_id),
    CONSTRAINT FK_Review_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id),
    CONSTRAINT CHK_Review_Rating CHECK (rating BETWEEN 1 AND 5)
);
GO

-- ASSIGN_TO (shipper -> region)
CREATE TABLE dbo.Assign_to (
    shipper_id INT NOT NULL,
    region_id INT NOT NULL,
    CONSTRAINT PK_Assign PRIMARY KEY (shipper_id, region_id),
    CONSTRAINT FK_Assign_Shipper FOREIGN KEY (shipper_id) REFERENCES dbo.Shipper(shipper_id),
    CONSTRAINT FK_Assign_Region FOREIGN KEY (region_id) REFERENCES dbo.Region(region_id)
);
GO

-- HANDLE (order handled by staff)
CREATE TABLE dbo.Handle (
    order_id INT NOT NULL,
    personnel_id INT NOT NULL,
    handled_at DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_Handle PRIMARY KEY (order_id, personnel_id),
    CONSTRAINT FK_Handle_Order FOREIGN KEY (order_id) REFERENCES dbo.Orders(order_id),
    CONSTRAINT FK_Handle_Personnel FOREIGN KEY (personnel_id) REFERENCES dbo.Store_Personnel(personnel_id)
);
GO

-- USEVOUCHER
CREATE TABLE dbo.UseVoucher (
    order_id INT PRIMARY KEY,
    voucher_id INT NOT NULL,
    applied_amount DECIMAL(10,2) DEFAULT 0.00,
    CONSTRAINT FK_UseVoucher_Order FOREIGN KEY (order_id) REFERENCES dbo.Orders(order_id),
    CONSTRAINT FK_UseVoucher_Voucher FOREIGN KEY (voucher_id) REFERENCES dbo.Voucher(voucher_id),
    CONSTRAINT CHK_UseVoucher_AppliedAmount CHECK (applied_amount IS NULL OR applied_amount >= 0)
);
GO
