-- ============================================================================
-- DataCo Supply Chain Analytics - Day 2: Star Schema for Orders
-- Source: dbo.DataCoSupplyChainDataset (180,519 order lines / 65,752 orders)
-- ============================================================================
USE dataco;
GO

-- Drop tables in dependency order if re-running
DROP TABLE IF EXISTS dbo.fact_orders;
DROP TABLE IF EXISTS dbo.dim_product;
DROP TABLE IF EXISTS dbo.dim_customer;
DROP TABLE IF EXISTS dbo.dim_geography;
DROP TABLE IF EXISTS dbo.dim_date;
GO

-- 1. dim_product (118 rows) - Conformed dimension linking orders & pageviews
CREATE TABLE dbo.dim_product (
    Product_Card_Id INT          NOT NULL PRIMARY KEY,
    Product_Name    NVARCHAR(100) NOT NULL,
    Product_Price   FLOAT         NULL,
    Product_Status  TINYINT       NULL, -- 0 = available, 1 = not available
    Product_Image   NVARCHAR(255) NULL,
    Category_Id     INT           NULL,
    Category_Name   NVARCHAR(100) NULL,
    Department_Id   INT           NULL,
    Department_Name NVARCHAR(100) NULL
);

INSERT INTO dbo.dim_product (
    Product_Card_Id, Product_Name, Product_Price, Product_Status,
    Product_Image, Category_Id, Category_Name, Department_Id, Department_Name
)
SELECT DISTINCT
    Product_Card_Id,
    LTRIM(RTRIM(Product_Name)),
    Product_Price,
    Product_Status,
    LTRIM(RTRIM(Product_Image)),
    Category_Id,
    LTRIM(RTRIM(Category_Name)),
    Department_Id,
    LTRIM(RTRIM(Department_Name))
FROM dbo.DataCoSupplyChainDataset;
GO

-- 2. dim_customer (20,652 rows) - Customer + Store location
CREATE TABLE dbo.dim_customer (
    Customer_Id      INT           NOT NULL PRIMARY KEY,
    Customer_Fname   NVARCHAR(50)  NULL,
    Customer_Lname   NVARCHAR(50)  NULL,
    Customer_Segment NVARCHAR(50)  NULL,
    Customer_City    NVARCHAR(100) NULL,
    Customer_State   NVARCHAR(50)  NULL,
    Customer_Country NVARCHAR(50)  NULL,
    Customer_Street  NVARCHAR(100) NULL,
    Customer_Zipcode INT           NULL,
    Store_Latitude   FLOAT         NULL,
    Store_Longitude  FLOAT         NULL
);

INSERT INTO dbo.dim_customer (
    Customer_Id, Customer_Fname, Customer_Lname, Customer_Segment,
    Customer_City, Customer_State, Customer_Country, Customer_Street,
    Customer_Zipcode, Store_Latitude, Store_Longitude
)
SELECT
    Customer_Id,
    MAX(Customer_Fname),
    MAX(Customer_Lname),
    MAX(Customer_Segment),
    MAX(Customer_City),
    MAX(Customer_State),
    MAX(Customer_Country),
    MAX(Customer_Street),
    MAX(Customer_Zipcode),
    MAX(Latitude),
    MAX(Longitude)
FROM dbo.DataCoSupplyChainDataset
GROUP BY Customer_Id;
GO

-- 3. dim_geography (3,772 rows) - Delivery destination
CREATE TABLE dbo.dim_geography (
    Geo_Id        INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Market        NVARCHAR(50)  NULL,
    Order_Region  NVARCHAR(50)  NULL,
    Order_Country NVARCHAR(100) NULL,
    Order_State   NVARCHAR(100) NULL,
    Order_City    NVARCHAR(100) NULL
);

INSERT INTO dbo.dim_geography (Market, Order_Region, Order_Country, Order_State, Order_City)
SELECT DISTINCT
    Market,
    Order_Region,
    Order_Country,
    Order_State,
    Order_City
FROM dbo.DataCoSupplyChainDataset;
GO

-- 4. dim_date (Calendar from 2015-01-01 to 2018-12-31)
CREATE TABLE dbo.dim_date (
    Date_Key     INT         NOT NULL PRIMARY KEY, -- YYYYMMDD
    Full_Date    DATE        NOT NULL,
    [Year]       INT         NOT NULL,
    [Quarter]    INT         NOT NULL,
    [Month]      INT         NOT NULL,
    Month_Name   VARCHAR(15) NOT NULL,
    [Day]        INT         NOT NULL,
    Day_Of_Week  INT         NOT NULL,
    Day_Name     VARCHAR(15) NOT NULL
);

;WITH DateRange AS (
    SELECT CAST('2015-01-01' AS DATE) AS d
    UNION ALL
    SELECT DATEADD(DAY, 1, d)
    FROM DateRange
    WHERE d < '2018-12-31'
)
INSERT INTO dbo.dim_date (Date_Key, Full_Date, [Year], [Quarter], [Month], Month_Name, [Day], Day_Of_Week, Day_Name)
SELECT
    CONVERT(INT, FORMAT(d, 'yyyyMMdd')),
    d,
    YEAR(d),
    DATEPART(QUARTER, d),
    MONTH(d),
    DATENAME(MONTH, d),
    DAY(d),
    DATEPART(WEEKDAY, d),
    DATENAME(WEEKDAY, d)
FROM DateRange
OPTION (MAXRECURSION 2000);
GO

-- 5. fact_orders (180,519 rows - grain: Order_Item_Id)
CREATE TABLE dbo.fact_orders (
    Order_Item_Id               INT          NOT NULL PRIMARY KEY,
    Order_Id                    INT          NOT NULL,
    Order_Date_Key              INT          NOT NULL,
    Shipping_Date_Key           INT          NOT NULL,
    Order_DateTime              DATETIME2    NOT NULL,
    Shipping_DateTime           DATETIME2    NOT NULL,
    Customer_Id                 INT          NOT NULL,
    Product_Card_Id             INT          NOT NULL,
    Geo_Id                      INT          NOT NULL,
    Payment_Type                NVARCHAR(50) NULL,
    Order_Status                NVARCHAR(50) NULL,
    Shipping_Mode               NVARCHAR(50) NULL,
    Delivery_Status             NVARCHAR(50) NULL,
    Late_Delivery_Risk          BIT          NULL,
    Days_For_Shipping_Real      TINYINT      NULL,
    Days_For_Shipment_Scheduled TINYINT      NULL,
    Shipping_Delay_Days         SMALLINT     NULL,
    Is_On_Time_Line             BIT          NOT NULL,
    Order_Item_Quantity         TINYINT      NULL,
    Order_Item_Product_Price    FLOAT        NULL,
    Sales                       FLOAT        NULL,
    Order_Item_Discount         FLOAT        NULL,
    Order_Item_Discount_Rate    FLOAT        NULL,
    Order_Item_Total            FLOAT        NULL,
    Order_Profit_Per_Order      FLOAT        NULL,
    Order_Item_Profit_Ratio     FLOAT        NULL,
    CONSTRAINT FK_fact_orders_product  FOREIGN KEY (Product_Card_Id) REFERENCES dbo.dim_product(Product_Card_Id),
    CONSTRAINT FK_fact_orders_customer FOREIGN KEY (Customer_Id)     REFERENCES dbo.dim_customer(Customer_Id),
    CONSTRAINT FK_fact_orders_geo      FOREIGN KEY (Geo_Id)          REFERENCES dbo.dim_geography(Geo_Id),
    CONSTRAINT FK_fact_orders_odate    FOREIGN KEY (Order_Date_Key)  REFERENCES dbo.dim_date(Date_Key),
    CONSTRAINT FK_fact_orders_sdate    FOREIGN KEY (Shipping_Date_Key) REFERENCES dbo.dim_date(Date_Key)
);

INSERT INTO dbo.fact_orders (
    Order_Item_Id, Order_Id, Order_Date_Key, Shipping_Date_Key,
    Order_DateTime, Shipping_DateTime, Customer_Id, Product_Card_Id, Geo_Id,
    Payment_Type, Order_Status, Shipping_Mode, Delivery_Status, Late_Delivery_Risk,
    Days_For_Shipping_Real, Days_For_Shipment_Scheduled, Shipping_Delay_Days, Is_On_Time_Line,
    Order_Item_Quantity, Order_Item_Product_Price, Sales, Order_Item_Discount,
    Order_Item_Discount_Rate, Order_Item_Total, Order_Profit_Per_Order, Order_Item_Profit_Ratio
)
SELECT
    s.Order_Item_Id,
    s.Order_Id,
    CONVERT(INT, FORMAT(CAST(s.order_date_DateOrders AS DATE), 'yyyyMMdd')),
    CONVERT(INT, FORMAT(CAST(s.shipping_date_DateOrders AS DATE), 'yyyyMMdd')),
    s.order_date_DateOrders,
    s.shipping_date_DateOrders,
    s.Customer_Id,
    s.Product_Card_Id,
    g.Geo_Id,
    s.[Type],
    s.Order_Status,
    s.Shipping_Mode,
    s.Delivery_Status,
    s.Late_delivery_risk,
    s.Days_for_shipping_real,
    s.Days_for_shipment_scheduled,
    CAST(s.Days_for_shipping_real AS SMALLINT) - CAST(s.Days_for_shipment_scheduled AS SMALLINT),
    CASE 
        WHEN s.Delivery_Status IN ('Advance shipping', 'Shipping on time') THEN 1 
        ELSE 0 
    END,
    s.Order_Item_Quantity,
    s.Order_Item_Product_Price,
    s.Sales,
    s.Order_Item_Discount,
    s.Order_Item_Discount_Rate,
    s.Order_Item_Total,
    s.Order_Profit_Per_Order,
    s.Order_Item_Profit_Ratio
FROM dbo.DataCoSupplyChainDataset s
INNER JOIN dbo.dim_geography g
    ON  ISNULL(s.Market, '')        = ISNULL(g.Market, '')
    AND ISNULL(s.Order_Region, '')  = ISNULL(g.Order_Region, '')
    AND ISNULL(s.Order_Country, '') = ISNULL(g.Order_Country, '')
    AND ISNULL(s.Order_State, '')   = ISNULL(g.Order_State, '')
    AND ISNULL(s.Order_City, '')    = ISNULL(g.Order_City, '');
GO
