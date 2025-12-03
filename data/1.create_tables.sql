USE master;
GO
IF DB_ID('BrewAndBite') IS NOT NULL
BEGIN
    ALTER DATABASE BrewAndBite SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE BrewAndBite;
END
GO
CREATE DATABASE BrewAndBite;
GO
USE BrewAndBite;
GO

-- 1. USER
-- [FIX] Đã bỏ cột Username theo yêu cầu. Email sẽ đóng vai trò định danh.
CREATE TABLE [User] (
    User_ID INT IDENTITY(1000,1) PRIMARY KEY,
    Email NVARCHAR(150) NOT NULL UNIQUE,
    Password NVARCHAR(255) NOT NULL,
    First_Name NVARCHAR(80) NOT NULL,
    Last_Name NVARCHAR(80) NULL
    -- Role giữ lại để phân loại (Discriminator) dù hình vẽ ko ghi, nhưng cần thiết cho logic
    , Role NVARCHAR(30) CHECK (Role IN ('Customer','Shipper','Store_Personnel','Admin'))
);

-- 2. PHONE_NUMBER (Thuộc tính đa trị của User)
CREATE TABLE Phone_number (
    User_ID INT NOT NULL,
    Phone_no_User NVARCHAR(20) NOT NULL,
    PRIMARY KEY (User_ID, Phone_no_User),
    FOREIGN KEY (User_ID) REFERENCES [User](User_ID) ON DELETE CASCADE
);

-- 3. REGION & ADDRESS
CREATE TABLE Region (
    Region_ID INT IDENTITY(1,1) PRIMARY KEY,
    Region_Name NVARCHAR(120),
    City NVARCHAR(100), District NVARCHAR(100), Ward NVARCHAR(100)
);

CREATE TABLE Address (
    Address_ID INT IDENTITY(10,1) PRIMARY KEY,
    Region_ID INT NOT NULL FOREIGN KEY REFERENCES Region(Region_ID),
    House_number NVARCHAR(50), Street_name NVARCHAR(150)
);

-- 4. BRANCH
CREATE TABLE Branch (
    Branch_ID INT IDENTITY(100,1) PRIMARY KEY,
    Name NVARCHAR(150),
    Phone_number NVARCHAR(20),
    Open_Working_Time TIME,
    Close_Working_time TIME,
    Status NVARCHAR(20),
    Address NVARCHAR(255)
);

-- 5. CATEGORY & PRODUCT & BELONG_TO
CREATE TABLE Category (
    Category_ID INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100),
    Description NVARCHAR(MAX)
);

CREATE TABLE Product (
    Product_ID INT IDENTITY(200,1) PRIMARY KEY,
    Name NVARCHAR(150),
    Description NVARCHAR(MAX),
    Base_price DECIMAL(10,2),
    Status NVARCHAR(20)
);

CREATE TABLE Belong_to (
    Product_ID INT NOT NULL FOREIGN KEY REFERENCES Product(Product_ID),
    Category_ID INT NOT NULL FOREIGN KEY REFERENCES Category(Category_ID),
    PRIMARY KEY (Product_ID, Category_ID)
);

-- 6. OFFER (Product - Branch)
CREATE TABLE Offer (
    Product_ID INT NOT NULL,
    Branch_ID INT NOT NULL,
    Stock_Quantity INT DEFAULT 0,
    PRIMARY KEY (Product_ID, Branch_ID),
    FOREIGN KEY (Product_ID) REFERENCES Product(Product_ID),
    FOREIGN KEY (Branch_ID) REFERENCES Branch(Branch_ID)
);

-- 7. CUSTOMER & INTRODUCE
CREATE TABLE Customer (
    Customer_ID INT PRIMARY KEY FOREIGN KEY REFERENCES [User](User_ID),
    Loyalty_points INT DEFAULT 0, 
    Register_date DATE
);

CREATE TABLE Introduce (
    Referrer_ID INT NOT NULL FOREIGN KEY REFERENCES Customer(Customer_ID),
    Invitee_ID INT NOT NULL FOREIGN KEY REFERENCES Customer(Customer_ID),
    PRIMARY KEY (Referrer_ID, Invitee_ID)
);

-- Bảng HAS (Customer - Address)
CREATE TABLE Has (
    Customer_ID INT NOT NULL FOREIGN KEY REFERENCES Customer(Customer_ID),
    Has_Address INT NOT NULL FOREIGN KEY REFERENCES Address(Address_ID),
    PRIMARY KEY (Customer_ID, Has_Address)
);

-- 8. STORE_PERSONNEL
CREATE TABLE Store_Personnel (
    Store_Personnel_ID INT PRIMARY KEY FOREIGN KEY REFERENCES [User](User_ID),
    Role NVARCHAR(50),
    Address NVARCHAR(255),
    Work_at_Branch_ID INT FOREIGN KEY REFERENCES Branch(Branch_ID)
);

-- 9. VOUCHER & APPLY
CREATE TABLE Voucher (
    Voucher_ID INT IDENTITY(500,1) PRIMARY KEY,
    Name NVARCHAR(150),
    Discount_rate DECIMAL(5,2),
    Condition NVARCHAR(MAX),
    Validity_Start_date DATE, 
    Validity_End_date DATE,
    Release_Quantity INT,
    Release_Store_Personnel_ID INT FOREIGN KEY REFERENCES Store_Personnel(Store_Personnel_ID)
);

CREATE TABLE Apply (
    Voucher_ID INT NOT NULL FOREIGN KEY REFERENCES Voucher(Voucher_ID),
    Brand_ID INT NOT NULL FOREIGN KEY REFERENCES Branch(Branch_ID),
    Quantity INT,
    PRIMARY KEY (Voucher_ID, Brand_ID)
);

-- 10. SHIPPER & ASSIGN_TO
CREATE TABLE Shipper (
    Shipper_ID INT PRIMARY KEY FOREIGN KEY REFERENCES [User](User_ID),
    Plate_No NVARCHAR(20), 
    Address NVARCHAR(255),
    Active_status BIT
);

CREATE TABLE Assign_to (
    Shipper_ID INT NOT NULL FOREIGN KEY REFERENCES Shipper(Shipper_ID),
    Region_ID INT NOT NULL FOREIGN KEY REFERENCES Region(Region_ID),
    PRIMARY KEY (Shipper_ID, Region_ID)
);

-- 11. ORDER & DELIVERED_TO
CREATE TABLE [Order] (
    Order_ID INT IDENTITY(9000,1) PRIMARY KEY,
    Order_time DATETIME2,
    Note NVARCHAR(MAX),
    Status NVARCHAR(30) DEFAULT N'Còn',
    Branch_ID INT NOT NULL FOREIGN KEY REFERENCES Branch(Branch_ID),
    Place_Customer_ID INT NOT NULL FOREIGN KEY REFERENCES Customer(Customer_ID),
    Total_Amount DECIMAL(18,2) DEFAULT 0   -- Được: Tạm thời để đây đã nha, nếu không dùng sẽ comment và sửa trigger.
);

-- Bảng DELIVERED_TO (Order - Address)
CREATE TABLE Delivered_to (
    Order_ID INT NOT NULL UNIQUE FOREIGN KEY REFERENCES [Order](Order_ID),
    Delivered_to_Address INT NOT NULL FOREIGN KEY REFERENCES Address(Address_ID),
    PRIMARY KEY (Order_ID, Delivered_to_Address)
);

-- 12. INCLUDE
CREATE TABLE Include (
    Order_ID INT NOT NULL FOREIGN KEY REFERENCES [Order](Order_ID),
    Product_ID INT NOT NULL FOREIGN KEY REFERENCES Product(Product_ID),
    Quantity INT,
    PRIMARY KEY (Order_ID, Product_ID)
);

-- 13. PAYMENT & PAID_BY
CREATE TABLE Payment (
    Payment_ID INT IDENTITY(7000,1) PRIMARY KEY,
    Method NVARCHAR(20), 
    Status NVARCHAR(20), 
    Charge_date DATETIME2
);

-- Bảng PAID_BY (Order - Payment)
CREATE TABLE Paid_by (
    Order_ID INT NOT NULL UNIQUE FOREIGN KEY REFERENCES [Order](Order_ID),
    Payment_ID INT NOT NULL UNIQUE FOREIGN KEY REFERENCES Payment(Payment_ID),
    PRIMARY KEY (Order_ID, Payment_ID)
);

-- 14. DELIVERY_RECORD
CREATE TABLE Delivery_record (
    Delivery_ID INT IDENTITY(8000,1) PRIMARY KEY,
    Start_time DATETIME2, 
    Delivered_time DATETIME2, 
    Status NVARCHAR(20),
    Note NVARCHAR(MAX),
    Deliver_Shipper_ID INT FOREIGN KEY REFERENCES Shipper(Shipper_ID),
    Has_Order_ID INT NOT NULL UNIQUE FOREIGN KEY REFERENCES [Order](Order_ID)
);

-- 15. USE (Order - Voucher)
CREATE TABLE [Use] (
    Order_ID INT PRIMARY KEY FOREIGN KEY REFERENCES [Order](Order_ID),
    Voucher_ID INT NOT NULL FOREIGN KEY REFERENCES Voucher(Voucher_ID)
);

-- 16. HANDLE & REVIEW
CREATE TABLE Handle (
    Order_ID INT NOT NULL FOREIGN KEY REFERENCES [Order](Order_ID),
    Store_Personnel_ID INT NOT NULL FOREIGN KEY REFERENCES Store_Personnel(Store_Personnel_ID),
    PRIMARY KEY (Order_ID, Store_Personnel_ID)
);

CREATE TABLE Review (
    Customer_ID INT NOT NULL FOREIGN KEY REFERENCES Customer(Customer_ID),
    Product_ID INT NOT NULL FOREIGN KEY REFERENCES Product(Product_ID),
    Content NVARCHAR(MAX), 
    Rating INT, 
    Date DATETIME2,
    PRIMARY KEY (Customer_ID, Product_ID)
);
GO