USE SSIS_DB;
GO

/* ================
    1) FactOrders
   ================ */
IF OBJECT_ID('dbo.FactOrders', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.FactOrders
    (
        Order_ID      INT            NOT NULL,
        Order_Date    DATE           NOT NULL,
        Due_Date      DATE           NOT NULL,
        Ship_Date     DATE           NULL,
        Customer_ID   INT            NOT NULL,
        SalesPersonID INT            NULL,
        TerritoryID   INT            NULL,
        ProductID     INT            NOT NULL,
        Qty           SMALLINT       NOT NULL,
        Price         MONEY          NOT NULL,
        Discount      DECIMAL(5,4)   NOT NULL,
        Total         MONEY          NOT NULL,

        CONSTRAINT PK_FactOrders
            PRIMARY KEY (Order_ID, ProductID),

        CONSTRAINT FK_FactOrders_Custmer
            FOREIGN KEY (Customer_ID) REFERENCES dbo.DimCustomers(Customer_ID),

        CONSTRAINT FK_FactOrders_Employee
            FOREIGN KEY (SalesPersonID) REFERENCES dbo.DimEmployees(emp_id),

        CONSTRAINT FK_FactOrders_Product
            FOREIGN KEY (ProductID) REFERENCES dbo.DimProducts(productID)
    );
END
GO

/* ======================
    2) FactRetailOrders
   ====================== */
IF OBJECT_ID('dbo.FactRetailOrders', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.FactRetailOrders
    (
        Order_ID    INT            NOT NULL,
        Store_ID   INT            NOT NULL,
        City       NVARCHAR(30)   NULL,
        ProductID  INT            NOT NULL,
        UnitPrice  MONEY          NOT NULL,
        Quantity   SMALLINT       NOT NULL,
        Discount   DECIMAL(5,4)   NOT NULL,
        Total      MONEY          NOT NULL,
        InsertDate DATE           NOT NULL,

        CONSTRAINT PK_FactRetailOrders
            PRIMARY KEY (Order_ID, Store_ID, ProductID),
        
        CONSTRAINT FK_FactRetailOrders_Store
            FOREIGN KEY (Store_ID) REFERENCES dbo.DimStores(storeID),

        CONSTRAINT FK_FactRetailOrders_Product
            FOREIGN KEY (ProductID) REFERENCES dbo.DimProducts(productID)
    );
END
GO