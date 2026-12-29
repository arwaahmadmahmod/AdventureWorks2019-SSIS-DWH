USE SSIS_DB;
GO

/* ======================
      1) TransferTable 
   ======================*/
IF OBJECT_ID('dbo.TransfeTable', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.TransferTable
    (
        PackageName NVARCHAR(100) NOT NULL,
        TableName   NVARCHAR(100) NOT NULL,
        Start_Date  DATETIME      NOT NULL,
        End_Date    DATETIME      NULL,
        [Count]     INT           NOT NULL 

    );
END
GO

/* =============================================================
     2) mrrOrders (Sales.SalesOrderHeader + SalesOrderDetail) 
   =============================================================*/
IF OBJECT_ID('dbo.mrrOrders', 'U') IS NULL
BEGIN 
    CREATE TABLE dbo.mrrOrders
    (
        SalesOrderID         INT              NOT NULL,
        SalesOrderDetailID   INT              NOT NULL,
        OrderDate            DATE             NOT NULL,
        DueDate              DATE             NOT NULL,
        ShipDate             DATE             NULL,
        CustomerID           INT              NOT NULL,
        SalesPersonID        INT              NULL,
        TerritoryID          INT              NULL,
        ProductID            INT              NOT NULL,
        OrderQty             SMALLINT         NOT NULL,
        UnitPrice            MONEY            NOT NULL,
        UnitPriceDiscount    DECIMAL(5,4)     NOT NULL,
        ModifiedDate         DATETIME         NOT NULL
    );
END
GO

/* ======================================================================
     3) mrrEmployees (HR.Employee + Person + Phone + Email + Territory) 
   ======================================================================*/
IF OBJECT_ID('dbo.mrrEmployees', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.mrrEmployees
    (
        BusinessEntityID   INT           NOT NULL,
        FirstName          NVARCHAR(50)  NOT NULL,
        LastName           NVARCHAR(50)  NOT NULL,
        JobTitle           NVARCHAR(50)  NOT NULL,
        HireDate           DATE          NOT NULL,
        PhoneNumber        NVARCHAR(25)  NULL,
        EmailAddress       NVARCHAR(50)  NULL,
        TerritoryName      NVARCHAR(50)  NULL,
        CurrentFlag        BIT           NOT NULL,
        ModifiedDate       DATETIME      NOT NULL
    );
END
GO

/* ==============================================================
     4) mrrCustomers (Sales.Customer + Person/Store + Address) 
   ==============================================================*/
IF OBJECT_ID('dbo.mrrCustomers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.mrrCustomers
    (
        CustomerID       INT             NOT NULL,
        CustomerName     NVARCHAR(100)   NOT NULL,
        AddressLine      NVARCHAR(120)   NULL,
        City             NVARCHAR(30)    NULL,
        Region           NVARCHAR(50)    NULL,
        Country          NVARCHAR(50)    NULL,
        ModifiedDate     DATETIME        NOT NULL
    );
END
GO

/* ===============================================================
     5) mrrProducts (Production.Product + Subcategory + Category) 
   ===============================================================*/
IF OBJECT_ID('dbo.mrrProducts', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.mrrProducts
    (
        ProductID        INT             NOT NULL,
        ProductName      NVARCHAR(50)    NOT NULL,
        SubCategoryName  NVARCHAR(50)    NULL,
        CategoryName     NVARCHAR(50)    NULL,
        isActive         BIT             NOT NULL,
        ModifiedDate     DATETIME        NOT NULL
    );
END
GO

/* ==================================
     6) mrrStores - (Sales.Store)
   ================================== */
IF OBJECT_ID('dbo.mrrStores', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.mrrStores
    (
        StoreID         INT             NOT NULL,
        StoreName       NVARCHAR(100)   NOT NULL,
        Emp_id          INT             NULL,
        City            NVARCHAR(30)    NULL,
        isActive        BIT             NOT NULL,
        ModifiedDate    DATETIME        NOT NULL
    );
END
GO

/* ========================================
     7) mrrRetailers -  (Retailers.csv)
   ======================================== */
IF OBJECT_ID('dbo.mrrRetailers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.mrrRetailers
    (
        RetailerID   INT           NOT NULL,
        RetailerName NVARCHAR(100) NOT NULL,
        RetailerType NVARCHAR(50)  NULL,
        isActive     BIT           NOT NULL,
        UpdateDate   DATETIME      NOT NULL
    );
END
GO

/* ====================================================
     8) mrrRetailOrders -  (Mashbir.csv + Mega.csv)
   ==================================================== */
IF OBJECT_ID('dbo.mrrRetailOrders', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.mrrRetailOrders
    (
        OrderID    INT           NOT NULL,
        StoreID    INT           NOT NULL,
        City       NVARCHAR(30)  NULL,
        ProductID  INT           NOT NULL,
        UnitPrice  MONEY         NOT NULL,
        Quantity   SMALLINT      NOT NULL,
        Discount   DECIMAL(5,4)  NOT NULL,
        InsertDate DATE          NOT NULL
    );
END
GO