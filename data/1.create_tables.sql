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
CREATE TABLE [User] (
    User_ID INT IDENTITY(1000,1) PRIMARY KEY,
    Username NVARCHAR(50) NOT NULL UNIQUE,
    Email NVARCHAR(150) NOT NULL UNIQUE,
    Password NVARCHAR(255) NOT NULL,
    First_Name NVARCHAR(80) NOT NULL,
    Last_Name NVARCHAR(80) NULL,
    Role NVARCHAR(30) NOT NULL CHECK (Role IN ('Customer','Shipper','Store_Personnel','Admin')),
    Created_At DATETIME2 DEFAULT SYSUTCDATETIME()
);

-- 2. PHONE_NUMBER
CREATE TABLE Phone_number (
    User_ID INT NOT NULL,
    Phone_no NVARCHAR(20) NOT NULL,
    PRIMARY KEY (User_ID, Phone_no),
    FOREIGN KEY (User_ID) REFERENCES [User](User_ID) ON DELETE CASCADE
);

-- 3. REGION & ADDRESS
CREATE TABLE Region (
    Region_ID INT IDENTITY(1,1) PRIMARY KEY,
    Region_Name NVARCHAR(120) NOT NULL,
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
    Name NVARCHAR(150) NOT NULL,
    Phone_number NVARCHAR(20),
    Working_time NVARCHAR(100),
    Status NVARCHAR(20) DEFAULT 'mở cửa',
    Address_ID INT FOREIGN KEY REFERENCES Address(Address_ID)
);

-- 5. CATEGORY & PRODUCT & BELONG_TO
CREATE TABLE Category (
    Category_ID INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,
    Description NVARCHAR(MAX)
);
CREATE TABLE Product (
    Product_ID INT IDENTITY(200,1) PRIMARY KEY,
    Name NVARCHAR(150) NOT NULL,
    Description NVARCHAR(MAX),
    Base_price DECIMAL(10,2) NOT NULL,
    Status NVARCHAR(20) DEFAULT 'Đang bán',
    Last_modified_by INT NULL FOREIGN KEY REFERENCES [User](User_ID) -- Cột quan trọng cho Trigger
);
CREATE TABLE Belong_to (
    Product_ID INT NOT NULL FOREIGN KEY REFERENCES Product(Product_ID),
    Category_ID INT NOT NULL FOREIGN KEY REFERENCES Category(Category_ID),
    PRIMARY KEY (Product_ID, Category_ID)
);

-- 6. OFFER
CREATE TABLE Offer (
    Product_ID INT NOT NULL,
    Branch_ID INT NOT NULL,
    Stock_Quantity INT NOT NULL DEFAULT 0,
    PRIMARY KEY (Product_ID, Branch_ID),
    FOREIGN KEY (Product_ID) REFERENCES Product(Product_ID),
    FOREIGN KEY (Branch_ID) REFERENCES Branch(Branch_ID)
);

-- 7. VOUCHER & APPLY
CREATE TABLE Voucher (
    Voucher_ID INT IDENTITY(500,1) PRIMARY KEY,
    Name NVARCHAR(150),
    Discount_rate DECIMAL(5,2),
    Condition_text NVARCHAR(MAX),
    Validity_start DATE, Validity_end DATE
);
CREATE TABLE Apply (
    Voucher_ID INT NOT NULL FOREIGN KEY REFERENCES Voucher(Voucher_ID),
    Branch_ID INT NOT NULL FOREIGN KEY REFERENCES Branch(Branch_ID),
    Release_Quantity INT DEFAULT 100, Remaining_Quantity INT DEFAULT 100,
    PRIMARY KEY (Voucher_ID, Branch_ID)
);

-- 8. CUSTOMER & INTRODUCE
CREATE TABLE Customer (
    Customer_ID INT IDENTITY(1,1) PRIMARY KEY,
    User_ID INT NOT NULL UNIQUE FOREIGN KEY REFERENCES [User](User_ID),
    Loyalty_points INT DEFAULT 0, Register_date DATE DEFAULT GETDATE()
);
CREATE TABLE Introduce (
    Introducer_ID INT NOT NULL FOREIGN KEY REFERENCES Customer(Customer_ID),
    Invitee_ID INT NOT NULL FOREIGN KEY REFERENCES Customer(Customer_ID),
    Date DATETIME2 DEFAULT GETDATE(),
    PRIMARY KEY (Introducer_ID, Invitee_ID)
);

-- 9. SHIPPER & ASSIGN_TO
CREATE TABLE Shipper (
    Shipper_ID INT IDENTITY(1,1) PRIMARY KEY,
    User_ID INT NOT NULL UNIQUE FOREIGN KEY REFERENCES [User](User_ID),
    Plate_No NVARCHAR(20), Active_status BIT DEFAULT 1
);
CREATE TABLE Assign_to (
    Shipper_ID INT NOT NULL FOREIGN KEY REFERENCES Shipper(Shipper_ID),
    Region_ID INT NOT NULL FOREIGN KEY REFERENCES Region(Region_ID),
    PRIMARY KEY (Shipper_ID, Region_ID)
);

-- 10. STORE_PERSONNEL
CREATE TABLE Store_Personnel (
    Personnel_ID INT IDENTITY(1,1) PRIMARY KEY,
    User_ID INT NOT NULL UNIQUE FOREIGN KEY REFERENCES [User](User_ID),
    Role_in_store NVARCHAR(50),
    Work_at_Branch_ID INT FOREIGN KEY REFERENCES Branch(Branch_ID)
);

-- 11. ORDER
CREATE TABLE [Order] (
    Order_ID INT IDENTITY(9000,1) PRIMARY KEY,
    Order_time DATETIME2 DEFAULT SYSUTCDATETIME(),
    Note NVARCHAR(MAX),
    Total_base_price DECIMAL(12,2) DEFAULT 0,
    Status NVARCHAR(30) DEFAULT 'đã đặt',
    Customer_ID INT NOT NULL FOREIGN KEY REFERENCES Customer(Customer_ID),
    Delivered_To_Address_ID INT FOREIGN KEY REFERENCES Address(Address_ID)
);

-- 12. INCLUDE
CREATE TABLE Include (
    Order_ID INT NOT NULL FOREIGN KEY REFERENCES [Order](Order_ID),
    Product_ID INT NOT NULL,
    Branch_ID INT NOT NULL,
    Quantity INT NOT NULL,
    Unit_price DECIMAL(10,2),
    PRIMARY KEY (Order_ID, Product_ID),
    FOREIGN KEY (Product_ID, Branch_ID) REFERENCES Offer(Product_ID, Branch_ID)
);

-- 13. PAYMENT
CREATE TABLE Payment (
    Payment_ID INT IDENTITY(7000,1) PRIMARY KEY,
    Order_ID INT NOT NULL UNIQUE FOREIGN KEY REFERENCES [Order](Order_ID),
    Method NVARCHAR(20), Status NVARCHAR(20), Charge_date DATETIME2, Amount DECIMAL(12,2)
);

-- 14. DELIVERY_RECORD & HAS
CREATE TABLE Delivery_record (
    Delivery_ID INT IDENTITY(8000,1) PRIMARY KEY,
    Start_time DATETIME2, Delivered_time DATETIME2, Status NVARCHAR(20), Note NVARCHAR(MAX),
    Shipper_ID INT FOREIGN KEY REFERENCES Shipper(Shipper_ID)
);
CREATE TABLE Has (
    Order_ID INT NOT NULL UNIQUE FOREIGN KEY REFERENCES [Order](Order_ID),
    Delivery_ID INT NOT NULL UNIQUE FOREIGN KEY REFERENCES Delivery_record(Delivery_ID),
    PRIMARY KEY (Order_ID, Delivery_ID)
);

-- 15. USE
CREATE TABLE [Use] (
    Order_ID INT PRIMARY KEY FOREIGN KEY REFERENCES [Order](Order_ID),
    Voucher_ID INT NOT NULL FOREIGN KEY REFERENCES Voucher(Voucher_ID),
    Applied_Amount DECIMAL(10,2)
);

-- 16. HANDLE & REVIEW
CREATE TABLE Handle (
    Order_ID INT NOT NULL FOREIGN KEY REFERENCES [Order](Order_ID),
    Personnel_ID INT NOT NULL FOREIGN KEY REFERENCES Store_Personnel(Personnel_ID),
    Handled_at DATETIME2,
    PRIMARY KEY (Order_ID, Personnel_ID)
);
CREATE TABLE Review (
    Customer_ID INT NOT NULL FOREIGN KEY REFERENCES Customer(Customer_ID),
    Product_ID INT NOT NULL FOREIGN KEY REFERENCES Product(Product_ID),
    Content NVARCHAR(MAX), Rating INT CHECK (Rating BETWEEN 1 AND 5), Review_Date DATETIME2,
    PRIMARY KEY (Customer_ID, Product_ID)
);
GO