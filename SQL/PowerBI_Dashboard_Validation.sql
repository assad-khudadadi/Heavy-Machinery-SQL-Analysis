/*
    Heavy Machinery Sales Analysis
    Power BI Dashboard Validation

    Run against the cleaned heavymachinary database in SQL Server.
    Run each section separately when comparing results with Power BI.
*/

-- 01. Validate model relationships before comparing visual totals.
-- Expected result: IssueCount = 0 for all six checks.
-- The first three checks count invalid key groups.
-- The last three count sales rows without a matching dimension record.

SELECT 'Duplicate or null calendar dates' AS CheckName, COUNT(*) AS IssueCount
FROM (
    SELECT [Date]
    FROM dbo.HMCalendar
    GROUP BY [Date]
    HAVING COUNT(*) > 1 OR [Date] IS NULL
) AS k

UNION ALL

SELECT 'Duplicate or null store IDs', COUNT(*)
FROM (
    SELECT StoreID
    FROM dbo.HMStores
    GROUP BY StoreID
    HAVING COUNT(*) > 1 OR StoreID IS NULL
) AS k

UNION ALL

SELECT 'Duplicate or null channel keys', COUNT(*)
FROM (
    SELECT ChannelKey
    FROM dbo.HMChannel
    GROUP BY ChannelKey
    HAVING COUNT(*) > 1 OR ChannelKey IS NULL
) AS k

UNION ALL

SELECT 'Sales rows without a matching date', COUNT(*)
FROM dbo.HMsales AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.HMCalendar AS c
    WHERE c.[Date] = CAST(s.TransactionDate AS date)
)

UNION ALL

SELECT 'Sales rows without a matching store', COUNT(*)
FROM dbo.HMsales AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.HMStores AS st
    WHERE st.StoreID = s.StoreID
)

UNION ALL

SELECT 'Sales rows without a matching channel', COUNT(*)
FROM dbo.HMsales AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.HMChannel AS ch
    WHERE ch.ChannelKey = TRY_CONVERT(bigint, s.ChannelKey)
);


-- 02. Validate the Total Revenue card with all report filters cleared.
-- Compare the exact Power BI value. The card displays a rounded value of 6.50bn.
-- Cast before summing to avoid integer overflow.

SELECT SUM(CAST(Revenue AS bigint)) AS TotalRevenue
FROM dbo.HMsales;


-- 03. Validate the Total Invoices card with all report filters cleared.
-- Count each invoice once, even if it has multiple product lines.
-- Expected: 806,311 distinct invoices.

SELECT COUNT(DISTINCT Invoice) AS TotalInvoices
FROM dbo.HMsales;


-- 04. Validate the October 2007 point on the monthly revenue trend.
-- This also checks the Revenue card with Year = 2007 and Month = Oct.
-- Clear any other slicer selections before comparing.
-- Expected: 54,560,671.
-- The exclusive upper bound includes all transactions on October 31.

SELECT SUM(CAST(Revenue AS bigint)) AS October2007Revenue
FROM dbo.HMsales
WHERE TransactionDate >= '20071001'
  AND TransactionDate <  '20071101';


-- 05. Check the coverage of the last month in the sales data.
-- Observed: last sales date = 2013-01-02, month end = 2013-01-31.
-- The monthly trend excludes partial January 2013.
-- The KPI cards include all available sales within the selected filters.

SELECT
    MAX(CAST(TransactionDate AS date)) AS LastSalesDate,
    EOMONTH(MAX(TransactionDate)) AS LastDayOfThatMonth
FROM dbo.HMsales;

-- 06. Validate the Revenue by Sales Channel visual.
-- Power BI slicers: Year = 2007, all months.
-- Compare exact revenue values and the descending channel order.

SELECT
    ch.Channel,
    SUM(CAST(s.Revenue AS bigint)) AS TotalRevenue
FROM dbo.HMsales AS s
INNER JOIN dbo.HMChannel AS ch
    ON ch.ChannelKey = TRY_CONVERT(bigint, s.ChannelKey)
WHERE s.TransactionDate >= '20070101'
  AND s.TransactionDate <  '20080101'
GROUP BY ch.Channel
ORDER BY TotalRevenue DESC, ch.Channel;

-- 07. Validate the Top 10 Stores by Revenue visual.
-- Power BI slicers: Year = 2007, all months, all sales channels.
-- Compare the store IDs, their order, and the exact revenue values.

SELECT TOP (10)
    st.StoreID,
    SUM(CAST(s.Revenue AS bigint)) AS TotalRevenue
FROM dbo.HMsales AS s
INNER JOIN dbo.HMStores AS st
    ON st.StoreID = s.StoreID
WHERE s.TransactionDate >= '20070101'
  AND s.TransactionDate <  '20080101'
GROUP BY st.StoreID
ORDER BY TotalRevenue DESC, st.StoreID;
-- 08. Validate the Top 10 Store Details table.
-- Power BI filters: Year = 2007, no individual store selected.
-- Rank stores by revenue and count distinct invoices per store.
-- Match SQL and Power BI rows by StoreID.
-- SQL sorts by revenue, while the report table sorts by gross margin.

SELECT TOP (10)
    st.StoreID,
    st.CityName,
    st.CountryName,
    SUM(CAST(s.Revenue AS bigint)) AS TotalRevenue,
    COUNT(DISTINCT s.Invoice) AS TotalInvoices
FROM dbo.HMsales AS s
INNER JOIN dbo.HMStores AS st
    ON st.StoreID = s.StoreID
WHERE s.TransactionDate >= '20070101'
  AND s.TransactionDate <  '20080101'
GROUP BY st.StoreID, st.CityName, st.CountryName
ORDER BY TotalRevenue DESC, st.StoreID;

-- 09. Validate gross profit and gross margin for store NT780 in 2007.
-- Cost is per unit. Multiply by quantity before summing.

WITH StoreTotals AS (
    SELECT
        SUM(CAST(Revenue AS bigint)) AS TotalRevenue,
        SUM(CAST(Qty AS bigint) * CAST(Cost AS bigint)) AS TotalCost
    FROM dbo.HMsales
    WHERE StoreID = 'NT780'
      AND TransactionDate >= '20070101'
      AND TransactionDate <  '20080101'
)
SELECT
    TotalRevenue,
    TotalCost,
    TotalRevenue - TotalCost AS GrossProfit,
    CAST(
        100.0 * (TotalRevenue - TotalCost) / NULLIF(TotalRevenue, 0)
        AS decimal(10, 2)
    ) AS GrossMarginPct
FROM StoreTotals;

-- 10. Validate revenue by product category with all report filters cleared.
-- Validate Power BI revenue by product category.
SELECT
    pc.CategoryName,
    SUM(CAST(s.Revenue AS bigint)) AS TotalRevenue
FROM dbo.HMsales AS s
INNER JOIN dbo.HMProducts AS p
    ON p.ProductKey = s.ProductKey
INNER JOIN dbo.HMProductSubcategory AS ps
    ON ps.SubCategoryKey = p.SubCategoryKey
INNER JOIN dbo.HMProductCategory AS pc
    ON pc.CategoryKey = ps.CategoryKey
GROUP BY pc.CategoryName
ORDER BY pc.CategoryName;

-- 11. Validate revenue by customer industry with all report filters cleared.
-- Validate Power BI revenue by customer industry.
SELECT
    c.Industry,
    SUM(CAST(s.Revenue AS bigint)) AS TotalRevenue
FROM dbo.HMsales AS s
INNER JOIN dbo.HMCustomers AS c
    ON c.CustomerKey = s.CustomerKey
GROUP BY c.Industry
ORDER BY c.Industry;

-- 12. Validate subcategory revenue shares for store NT780 in 2007.
-- Calculate store and category totals before filtering to Industrial.

WITH SubcategoryRevenue AS (
    SELECT
        pc.CategoryName,
        ps.SubCategoryName,
        SUM(CAST(s.Revenue AS bigint)) AS Revenue
    FROM dbo.HMsales AS s
    INNER JOIN dbo.HMProducts AS p
        ON p.ProductKey = s.ProductKey
    INNER JOIN dbo.HMProductSubcategory AS ps
        ON ps.SubCategoryKey = p.SubCategoryKey
    INNER JOIN dbo.HMProductCategory AS pc
        ON pc.CategoryKey = ps.CategoryKey
    WHERE s.StoreID = 'NT780'
      AND s.TransactionDate >= '20070101'
      AND s.TransactionDate <  '20080101'
    GROUP BY pc.CategoryName, ps.SubCategoryName
),
RevenueWithTotals AS (
    SELECT
        CategoryName,
        SubCategoryName,
        Revenue,
        SUM(Revenue) OVER () AS StoreRevenue,
        SUM(Revenue) OVER (PARTITION BY CategoryName) AS CategoryRevenue
    FROM SubcategoryRevenue
)
SELECT
    SubCategoryName,
    Revenue,
    StoreRevenue,
    CategoryRevenue,
    CAST(100.0 * Revenue / NULLIF(StoreRevenue, 0) AS decimal(6, 2))
        AS StoreRevenuePct,
    CAST(100.0 * Revenue / NULLIF(CategoryRevenue, 0) AS decimal(6, 2))
        AS ParentRevenuePct
FROM RevenueWithTotals
WHERE CategoryName = 'Industrial'
ORDER BY Revenue DESC;

-- 13. Validate the Dynamic Key Insight for NT780 in 2007 and IT566 in 2008.
-- Calculate store totals across all subcategories before selecting the leader.

WITH SubcategoryTotals AS (
    SELECT
        s.StoreID,
        YEAR(s.TransactionDate) AS SalesYear,
        pc.CategoryName,
        ps.SubCategoryName,
        SUM(CAST(s.Revenue AS bigint)) AS Revenue,
        SUM(CAST(s.Qty AS bigint) * CAST(s.Cost AS bigint)) AS TotalCost
    FROM dbo.HMsales AS s
    INNER JOIN dbo.HMProducts AS p
        ON p.ProductKey = s.ProductKey
    INNER JOIN dbo.HMProductSubcategory AS ps
        ON ps.SubCategoryKey = p.SubCategoryKey
    INNER JOIN dbo.HMProductCategory AS pc
        ON pc.CategoryKey = ps.CategoryKey
    WHERE (s.StoreID = 'NT780'
           AND s.TransactionDate >= '20070101'
           AND s.TransactionDate <  '20080101')
       OR (s.StoreID = 'IT566'
           AND s.TransactionDate >= '20080101'
           AND s.TransactionDate <  '20090101')
    GROUP BY
        s.StoreID, YEAR(s.TransactionDate),
        pc.CategoryName, ps.SubCategoryName
),
RankedSubcategories AS (
    SELECT
        *,
        SUM(Revenue) OVER (PARTITION BY StoreID, SalesYear) AS StoreRevenue,
        SUM(TotalCost) OVER (PARTITION BY StoreID, SalesYear) AS StoreCost,
        ROW_NUMBER() OVER (
            PARTITION BY StoreID, SalesYear
            ORDER BY Revenue DESC, CategoryName, SubCategoryName
        ) AS RevenueRank
    FROM SubcategoryTotals
)
SELECT
    StoreID,
    SalesYear,
    SubCategoryName AS TopSubcategory,
    CAST(100.0 * Revenue / NULLIF(StoreRevenue, 0)
        AS decimal(6, 2)) AS StoreRevenueSharePct,
    CAST(100.0 * (Revenue - TotalCost) / NULLIF(Revenue, 0)
        AS decimal(6, 2)) AS SubcategoryGrossMarginPct,
    CAST(100.0 * (StoreRevenue - StoreCost) / NULLIF(StoreRevenue, 0)
        AS decimal(6, 2)) AS StoreGrossMarginPct
FROM RankedSubcategories
WHERE RevenueRank = 1
  AND Revenue > 0
ORDER BY SalesYear, StoreID;
