USE SSIS_DB;
GO

/* ================
     1) stgOrders 
   ================ */
IF OBJECT_ID('dbo.stgOrders', 'U') IS NULL
BEGIN
    CREATE TABLE stgOrders
    (
        Order_ID             INT            NOT NULL,
        SalesOrderDetailID   INT            NOT NULL,
        Order_Date           DATE           NOT NULL,
        Due_Date             DATE           NOT NULL,
        Ship_Date            DATE           NULL,
        Customer_ID          INT            NOT NULL,
        SalesPersonID        INT            NULL,
        TerritoryID          INT            NULL,
        ProductID            INT            NOT NULL,
        Qty                  SMALLINT       NOT NULL,
        Price                MONEY          NOT NULL,
        Discount             DECIMAL(5,4)   NOT NULL
    );
END
GO

/* =====================
    2) stgRetailOrders 
   ===================== */
IF OBJECT_ID('dbo.stgRetailOrders', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.stgRetailOrders
    (
        Order_ID    INT           NOT NULL,
        Store_ID    INT           NOT NULL,
        City        NVARCHAR(30)  NULL,
        ProductID   INT           NOT NULL,
        UnitPrice   MONEY         NOT NULL,
        Quantity    SMALLINT      NOT NULL,
        Discount    DECIMAL(5,4)  NOT NULL,
        InsertDate  DATE          NOT NULL
    );
END
GO

/* ==================
    3) stgEmployees 
   ================== */
IF OBJECT_ID('dbo.stgEmployees', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.stgEmployees
    (
        emp_id         INT           NOT NULL,
        First_Name     NVARCHAR(50)  NOT NULL,
        Last_Name      NVARCHAR(50)  NOT NULL,
        Job_Title      NVARCHAR(50)  NOT NULL,
        Hire_Date      DATE          NOT NULL,
        Phone_Number   NVARCHAR(25)  NULL,
        Email_Address  NVARCHAR(50)  NULL,
        Territory_Name NVARCHAR(50)  NULL,
        isEngineer     BIT           NOT NULL,
        isActive       BIT           NOT NULL,
        UpdateDate     DATETIME      NOT NULL
    );
END
GO

/* ==================
    4) stgCustomers
   ================== */
IF OBJECT_ID('dbo.stgCustomers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.stgCustomers
    (
        Customer_ID   INT             NOT NULL,
        [Name]        NVARCHAR(100)   NOT NULL,
        [Address]     NVARCHAR(120)   NULL,
        City          NVARCHAR(30)    NULL,
        Region        NVARCHAR(50)    NULL,
        Country       NVARCHAR(50)    NULL,
        UpdateDate    DATETIME        NOT NULL
    );
END
GO

/* =================
    5) stgProducts
   ================= */
IF OBJECT_ID('dbo.stgProducts', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.stgProducts
    (
        productID          INT            NOT NULL,
        Product_Name       NVARCHAR(50)   NOT NULL,
        Sub_Category_Name  NVARCHAR(50)   NULL,
        Category_Name      NVARCHAR(50)   NULL,
        UpdateDate         DATETIME       NOT NULL,
        isActive           BIT            NOT NULL
    );
END
GO

/* ==========================================
    6) stgStores - mrrRetailers + mrrStores
   ========================================== */
IF OBJECT_ID('dbo.stgStores', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.stgStores
    (
        storeID      INT            NOT NULL,
        StoreName    NVARCHAR(100)  NOT NULL,
        Emp_id       INT            NULL,
        RetailerID   INT            NULL,
        City         NVARCHAR(30)   NULL,
        isRetailer   BIT            NOT NULL,
        UpdateDate   DATETIME       NOT NULL,
        isActive     BIT            NOT NULL
    );
END
GO

/* =================
    7) stgRetailers
   ================= */
IF OBJECT_ID('dbo.stgRetailers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.stgRetailers
    (
        Retailer_ID  INT            NOT NULL,
        RetailerName NVARCHAR(100)  NOT NULL,
        RetailerType VARCHAR(50)    NULL,
        isActive     BIT            NOT NULL,
        UpdateDate   DATETIME       NOT NULL
    );
END
GO