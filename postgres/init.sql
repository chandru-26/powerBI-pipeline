-- ==========================================
-- PostgreSQL Analytics Database Schema
-- ==========================================

-- 1. Create Dimension Tables
CREATE TABLE DimCustomer (
    CustomerKey SERIAL PRIMARY KEY,
    CustomerID INT NOT NULL,
    FirstName VARCHAR(50),
    LastName VARCHAR(50),
    Email VARCHAR(100),
    CreatedAt TIMESTAMP
);

CREATE TABLE DimProduct (
    ProductKey SERIAL PRIMARY KEY,
    ProductID INT NOT NULL,
    ProductName VARCHAR(100),
    Category VARCHAR(50),
    Price DECIMAL(10,2)
);

-- 2. Create Fact Tables
CREATE TABLE FactOrders (
    OrderKey SERIAL PRIMARY KEY,
    OrderID INT NOT NULL,
    CustomerKey INT REFERENCES DimCustomer(CustomerKey),
    OrderDate TIMESTAMP,
    TotalAmount DECIMAL(10,2)
);

CREATE TABLE FactSales (
    SalesKey SERIAL PRIMARY KEY,
    OrderKey INT REFERENCES FactOrders(OrderKey),
    ProductKey INT REFERENCES DimProduct(ProductKey),
    Quantity INT,
    SaleAmount DECIMAL(10,2)
);

CREATE TABLE FactShipments (
    ShipmentKey SERIAL PRIMARY KEY,
    ShipmentID INT NOT NULL,
    OrderKey INT REFERENCES FactOrders(OrderKey),
    TrackingNumber VARCHAR(50),
    ShipDate TIMESTAMP,
    Status VARCHAR(20)
);

-- 3. Indexes for performance
CREATE INDEX idx_dimcustomer_customerid ON DimCustomer(CustomerID);
CREATE INDEX idx_dimproduct_productid ON DimProduct(ProductID);
CREATE INDEX idx_factorders_orderid ON FactOrders(OrderID);
CREATE INDEX idx_factshipments_shipmentid ON FactShipments(ShipmentID);
