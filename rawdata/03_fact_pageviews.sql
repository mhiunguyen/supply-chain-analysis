-- ============================================================================
-- DataCo Supply Chain Analytics - Day 2 (Part 3): Build fact_pageviews
-- Source: dbo.stg_pageviews (469,977 rows) -> dbo.fact_pageviews
-- Conformed link: dbo.dim_product (LEFT JOIN to retain all 469,977 views)
-- ============================================================================
USE dataco;
GO

DROP TABLE IF EXISTS dbo.fact_pageviews;
GO

CREATE TABLE dbo.fact_pageviews (
    Pageview_Id      INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Date_Key         INT               NOT NULL,
    View_DateTime    DATETIME2         NOT NULL,
    View_Hour        TINYINT           NULL,
    Product_Card_Id  INT               NULL, -- NULL for 4 products not in dim_product
    Raw_Product_Name NVARCHAR(255)     NULL,
    Raw_Category     NVARCHAR(100)     NULL,
    Raw_Department   NVARCHAR(100)     NULL,
    Client_IP        VARCHAR(45)       NULL,
    Page_URL         NVARCHAR(500)     NULL,
    CONSTRAINT FK_fact_pageviews_date    FOREIGN KEY (Date_Key)        REFERENCES dbo.dim_date(Date_Key),
    CONSTRAINT FK_fact_pageviews_product FOREIGN KEY (Product_Card_Id) REFERENCES dbo.dim_product(Product_Card_Id)
);
GO

;WITH ProductLookup AS (
    SELECT 
        LOWER(LTRIM(RTRIM(Product_Name))) AS Norm_Name,
        MIN(Product_Card_Id) AS Product_Card_Id
    FROM dbo.dim_product
    GROUP BY LOWER(LTRIM(RTRIM(Product_Name)))
)
INSERT INTO dbo.fact_pageviews (
    Date_Key, View_DateTime, View_Hour, Product_Card_Id,
    Raw_Product_Name, Raw_Category, Raw_Department, Client_IP, Page_URL
)
SELECT
    CONVERT(INT, FORMAT(CAST(TRY_CONVERT(DATETIME2, s.[Date], 101) AS DATE), 'yyyyMMdd')),
    TRY_CONVERT(DATETIME2, s.[Date], 101),
    s.[Hour],
    p.Product_Card_Id,
    LTRIM(RTRIM(s.Product)),
    LTRIM(RTRIM(s.Category)),
    LTRIM(RTRIM(s.Department)),
    s.ip,
    s.[url]
FROM dbo.stg_pageviews s
LEFT JOIN ProductLookup p
    ON LOWER(LTRIM(RTRIM(s.Product))) = p.Norm_Name;
GO
