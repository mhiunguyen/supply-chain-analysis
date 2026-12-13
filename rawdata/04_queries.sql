-- ============================================================================
-- DataCo Supply Chain Analytics - 04_queries.sql
-- Purpose: Baseline business KPIs & Power BI DAX reconciliation queries
-- ============================================================================
USE dataco;
GO

-- ============================================================================
-- 1. EXECUTIVE OVERVIEW (Page 1): Yearly Sales, Profit, Orders & Margin
-- ============================================================================
SELECT
    d.[Year],
    COUNT(DISTINCT f.Order_Id) AS Total_Orders,
    COUNT(*) AS Total_Order_Lines,
    ROUND(SUM(f.Sales), 2) AS Gross_Sales,
    ROUND(SUM(f.Order_Item_Total), 2) AS Net_Sales,
    ROUND(SUM(f.Order_Profit_Per_Order), 2) AS Total_Profit,
    CAST(100.0 * SUM(f.Order_Profit_Per_Order) / NULLIF(SUM(f.Order_Item_Total), 0) AS DECIMAL(5,2)) AS Profit_Margin_Pct
FROM dbo.fact_orders f
INNER JOIN dbo.dim_date d ON f.Order_Date_Key = d.Date_Key
GROUP BY d.[Year]
ORDER BY d.[Year];
GO

-- ============================================================================
-- 2. FULFILLMENT & OTIF BY SHIPPING MODE (Page 2): Order-level OTIF
--    Note: An order is On-Time only if ALL its lines are On-Time (MIN = 1)
-- ============================================================================
;WITH OrderFulfillment AS (
    SELECT
        Order_Id,
        Shipping_Mode,
        MIN(CAST(Is_On_Time_Line AS TINYINT)) AS Is_Order_On_Time,
        MAX(CASE WHEN Delivery_Status = 'Shipping canceled' THEN 1 ELSE 0 END) AS Is_Canceled,
        MAX(CAST(Shipping_Delay_Days AS FLOAT)) AS Max_Delay_Days
    FROM dbo.fact_orders
    GROUP BY Order_Id, Shipping_Mode
)
SELECT
    Shipping_Mode,
    COUNT(*) AS Total_Orders,
    SUM(CASE WHEN Is_Order_On_Time = 1 THEN 1 ELSE 0 END) AS On_Time_Orders,
    SUM(CASE WHEN Is_Canceled = 1 THEN 1 ELSE 0 END) AS Canceled_Orders,
    CAST(100.0 * SUM(CASE WHEN Is_Order_On_Time = 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS OTIF_All_Pct,
    CAST(100.0 * SUM(CASE WHEN Is_Order_On_Time = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN Is_Canceled = 0 THEN 1 ELSE 0 END), 0) AS DECIMAL(5,2)) AS OTIF_Excl_Canceled_Pct,
    CAST(AVG(CASE WHEN Is_Canceled = 0 THEN Max_Delay_Days END) AS DECIMAL(5,2)) AS Avg_Delay_Days
FROM OrderFulfillment
GROUP BY Shipping_Mode
ORDER BY Total_Orders DESC;
GO

-- ============================================================================
-- 3. PRODUCT & CATEGORY PERFORMANCE (Page 3): Top 10 Categories
-- ============================================================================
SELECT TOP 10
    p.Category_Name,
    p.Department_Name,
    COUNT(DISTINCT f.Order_Id) AS Total_Orders,
    SUM(CAST(f.Order_Item_Quantity AS INT)) AS Total_Units,
    ROUND(SUM(f.Order_Item_Total), 2) AS Net_Sales,
    ROUND(SUM(f.Order_Profit_Per_Order), 2) AS Total_Profit,
    CAST(100.0 * SUM(CASE WHEN f.Is_On_Time_Line = 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS On_Time_Line_Pct
FROM dbo.fact_orders f
INNER JOIN dbo.dim_product p ON f.Product_Card_Id = p.Product_Card_Id
GROUP BY p.Category_Name, p.Department_Name
ORDER BY Net_Sales DESC;
GO

-- ============================================================================
-- 4. GEOGRAPHY & CUSTOMER SEGMENT (Page 4): Market Performance & OTIF
-- ============================================================================
;WITH OrderGeo AS (
    SELECT
        f.Order_Id,
        g.Market,
        MIN(CAST(f.Is_On_Time_Line AS TINYINT)) AS Is_Order_On_Time,
        SUM(f.Order_Item_Total) AS Order_Net_Sales,
        SUM(f.Order_Profit_Per_Order) AS Order_Profit
    FROM dbo.fact_orders f
    INNER JOIN dbo.dim_geography g ON f.Geo_Id = g.Geo_Id
    GROUP BY f.Order_Id, g.Market
)
SELECT
    Market,
    COUNT(*) AS Total_Orders,
    ROUND(SUM(Order_Net_Sales), 2) AS Net_Sales,
    ROUND(SUM(Order_Profit), 2) AS Total_Profit,
    CAST(100.0 * SUM(CASE WHEN Is_Order_On_Time = 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS OTIF_Pct
FROM OrderGeo
GROUP BY Market
ORDER BY Net_Sales DESC;
GO

-- ============================================================================
-- 5. TRAFFIC x FULFILLMENT (Page 5): Overlap Period (2017-09-01 to 2018-01-31)
--    Aggregate each fact table in its own CTE before joining via dim_product
--    to prevent many-to-many fan-out.
-- ============================================================================
;WITH ViewsByProduct AS (
    SELECT
        Product_Card_Id,
        COUNT(*) AS Total_Pageviews
    FROM dbo.fact_pageviews
    WHERE Product_Card_Id IS NOT NULL
      AND Date_Key BETWEEN 20170901 AND 20180131
    GROUP BY Product_Card_Id
),
OrdersByProduct AS (
    SELECT
        Product_Card_Id,
        COUNT(DISTINCT Order_Id) AS Total_Orders,
        COUNT(*) AS Order_Lines,
        ROUND(SUM(Order_Item_Total), 2) AS Net_Sales,
        CAST(100.0 * SUM(CASE WHEN Is_On_Time_Line = 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS On_Time_Line_Pct
    FROM dbo.fact_orders
    WHERE Order_Date_Key BETWEEN 20170901 AND 20180131
    GROUP BY Product_Card_Id
)
SELECT TOP 15
    p.Product_Card_Id,
    p.Product_Name,
    p.Category_Name,
    v.Total_Pageviews,
    ISNULL(o.Total_Orders, 0) AS Total_Orders_Overlap,
    ISNULL(o.Net_Sales, 0) AS Net_Sales_Overlap,
    o.On_Time_Line_Pct
FROM ViewsByProduct v
INNER JOIN dbo.dim_product p ON v.Product_Card_Id = p.Product_Card_Id
LEFT JOIN OrdersByProduct o ON v.Product_Card_Id = o.Product_Card_Id
ORDER BY v.Total_Pageviews DESC;
GO
