USE [SSIS_DB];
GO

/* ==================
    1) DimEmployees
   ================== */
IF OBJECT_ID('dbo.DimEmployees', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimEmployees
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
        UpdateDate     DATETIME      NOT NULL,

        CONSTRAINT PK_DimEmployees PRIMARY KEY (emp_id)
    );
END
GO

/* ==================
    2) DimCustomers
   ================== */
IF OBJECT_ID('dbo.DimCustomers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimCustomers
    (
        Customer_ID INT           NOT NULL,
        [Name]      NVARCHAR(100) NOT NULL,
        [Address]   NVARCHAR(120) NULL,
        City        NVARCHAR(30)  NULL,
        Region      NVARCHAR(50)  NULL,
        Country     NVARCHAR(50)  NULL,
        UpdateDate  DATETIME      NOT NULL,

        CONSTRAINT PK_DimCustomers PRIMARY KEY (Customer_ID)
    );
END
GO

/* =================
    3) DimProducts
   ================= */
IF OBJECT_ID('dbo.DimProducts', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimProducts
    (
        productID         INT           NOT NULL,
        Product_Name      NVARCHAR(50)  NOT NULL,
        Sub_Category_Name NVARCHAR(50)  NULL,
        Category_Name     NVARCHAR(50)  NULL,
        UpdateDate        DATETIME      NOT NULL,
        isActive          BIT           NOT NULL,

        CONSTRAINT PK_DimProducts PRIMARY KEY (productID)
    );
END
GO

/* ==================
    4) DimRetailers
   ================== */
IF OBJECT_ID('dbo.DimRetailers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimRetailers
    (
        Retailer_ID  int           NOT NULL,
        RetailerName nvarchar(100) NOT NULL,
        RetailerType nvarchar(50)  NULL,
        isActive     bit           NOT NULL,
        UpdateDate   datetime      NOT NULL,

        CONSTRAINT PK_DimRetailers PRIMARY KEY (Retailer_ID)
    );
END
GO

/* =======================================
    5) DimStores
       FK -> DimEmployees, DimRetailers
   ======================================= */
IF OBJECT_ID('dbo.DimStores', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimStores
    (
        storeID    int           NOT NULL,
        StoreName  nvarchar(100) NOT NULL,
        Emp_id     int           NULL,
        RetailerID int           NULL,
        City       nvarchar(30)  NULL,
        isRetailer bit           NOT NULL,
        UpdateDate datetime      NOT NULL,
        isActive   bit           NOT NULL,

        CONSTRAINT PK_DimStores PRIMARY KEY (storeID),

        CONSTRAINT FK_DimStores_Emp
            FOREIGN KEY (Emp_id) REFERENCES dbo.DimEmployees(emp_id),

        CONSTRAINT FK_DimStores_Retailer
            FOREIGN KEY (RetailerID) REFERENCES dbo.DimRetailers(Retailer_ID),

        CONSTRAINT CK_DimStores_OneOwner
            CHECK (
                (isRetailer = 0 AND Emp_id IS NOT NULL AND RetailerID IS NULL)
                OR
                (isRetailer = 1 AND Emp_id IS NULL AND RetailerID IS NOT NULL)
            )
    );
END
GO

/* ========================================================
   6) DimProductsHistory
      SCD Type 2: Every poduct maybe has multiple record
   ======================================================== */
IF OBJECT_ID('dbo.DimProductsHistory', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimProductsHistory
    (
        productID         int           NOT NULL,
        Product_Name      nvarchar(50)  NOT NULL,
        Sub_Category_Name nvarchar(50)  NULL,
        Category_Name     nvarchar(50)  NULL,
        Insert_Date       datetime      NOT NULL,
        End_Date          datetime      NULL,

        CONSTRAINT PK_DimProductsHistory
            PRIMARY KEY (productID, Insert_Date)
    );
END
GO