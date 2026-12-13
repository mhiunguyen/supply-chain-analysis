USE dataco;

-- 1. Tổng số dòng
SELECT COUNT(*) AS total_rows FROM dbo.DataCoSupplyChainDataset;

-- 2. Tổng số cột
SELECT COUNT(*) AS total_columns 
FROM INFORMATION_SCHEMA.COLUMNS 
WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME = 'DataCoSupplyChainDataset';

-- 3. Khoảng ngày đặt hàng & giao hàng
SELECT 
    MIN(order_date_DateOrders) AS min_order_date,
    MAX(order_date_DateOrders) AS max_order_date,
    MIN(shipping_date_DateOrders) AS min_shipping_date,
    MAX(shipping_date_DateOrders) AS max_shipping_date
FROM dbo.DataCoSupplyChainDataset;

-- 4. Số dòng theo Shipping Mode
SELECT Shipping_Mode, COUNT(*) AS row_count
FROM dbo.DataCoSupplyChainDataset
GROUP BY Shipping_Mode
ORDER BY row_count DESC;