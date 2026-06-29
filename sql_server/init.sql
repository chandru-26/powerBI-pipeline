-- ==========================================
-- 1. Create Database and Enable CDC
-- ==========================================
CREATE DATABASE SourceDB;
GO

USE SourceDB;
GO

-- Enable CDC on the Database (SQL Server Agent must be running)
EXEC sys.sp_cdc_enable_db;
GO

-- ==========================================
-- 2. Create Sample Tables
-- ==========================================
CREATE TABLE Customers (
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    FirstName VARCHAR(50),
    LastName VARCHAR(50),
    Email VARCHAR(100),
    CreatedAt DATETIME DEFAULT GETDATE()
);

CREATE TABLE Products (
    ProductID INT IDENTITY(1,1) PRIMARY KEY,
    ProductName VARCHAR(100),
    Category VARCHAR(50),
    Price DECIMAL(10,2)
);

CREATE TABLE Orders (
    OrderID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID),
    OrderDate DATETIME DEFAULT GETDATE(),
    TotalAmount DECIMAL(10,2)
);

CREATE TABLE Shipments (
    ShipmentID INT IDENTITY(1,1) PRIMARY KEY,
    OrderID INT FOREIGN KEY REFERENCES Orders(OrderID),
    TrackingNumber VARCHAR(50),
    ShipDate DATETIME DEFAULT GETDATE(),
    Status VARCHAR(20)
);
GO

-- ==========================================
-- 3. Enable CDC on Tables
-- ==========================================
EXEC sys.sp_cdc_enable_table
    @source_schema = N'dbo',
    @source_name   = N'Customers',
    @role_name     = NULL,
    @supports_net_changes = 1;

EXEC sys.sp_cdc_enable_table
    @source_schema = N'dbo',
    @source_name   = N'Products',
    @role_name     = NULL,
    @supports_net_changes = 1;

EXEC sys.sp_cdc_enable_table
    @source_schema = N'dbo',
    @source_name   = N'Orders',
    @role_name     = NULL,
    @supports_net_changes = 1;

EXEC sys.sp_cdc_enable_table
    @source_schema = N'dbo',
    @source_name   = N'Shipments',
    @role_name     = NULL,
    @supports_net_changes = 1;
GO

-- ==========================================
-- 4. Insert Sample Data
-- ==========================================
INSERT INTO Customers (FirstName, LastName, Email) VALUES 
('John', 'Doe', 'john.doe@example.com'),
('Jane', 'Smith', 'jane.smith@example.com');

INSERT INTO Products (ProductName, Category, Price) VALUES 
('Laptop', 'Electronics', 1200.00),
('Desk', 'Furniture', 300.00);

INSERT INTO Orders (CustomerID, TotalAmount) VALUES 
(1, 1200.00),
(2, 300.00);

INSERT INTO Shipments (OrderID, TrackingNumber, Status) VALUES 
(1, 'TRK123456789', 'Shipped');
GO
