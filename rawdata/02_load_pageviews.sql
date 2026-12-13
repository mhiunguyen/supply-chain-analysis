-- ============================================================================
-- DataCo Supply Chain Analytics - Day 2 (Part 2): Load & Audit Pageviews
-- Source: tokenized_access_logs.csv (8 columns)
-- ============================================================================
USE dataco;
GO

DROP TABLE IF EXISTS dbo.stg_pageviews;
GO

CREATE TABLE dbo.stg_pageviews (
    Product    NVARCHAR(255) NULL,
    Category   NVARCHAR(100) NULL,
    [Date]     VARCHAR(30)   NULL,
    [Month]    VARCHAR(10)   NULL,
    [Hour]     TINYINT       NULL,
    Department NVARCHAR(100) NULL,
    ip         VARCHAR(45)   NULL,
    [url]      NVARCHAR(500) NULL
);
GO

BULK INSERT dbo.stg_pageviews
FROM 'C:\Temp\tokenized_access_logs.csv'
WITH (
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);
GO
