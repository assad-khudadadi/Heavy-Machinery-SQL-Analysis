# Power BI Semantic Model

## Sales Grain

`HMsales` is the fact table. Each row represents one product line on a sales invoice. An invoice can contain multiple product lines, so the report counts distinct invoice IDs when calculating Total Invoices.

## Model Relationships

The Power BI model has six tables. Five dimensions filter `HMsales` through active, one-to-many relationships with single-direction filtering from the dimension to the fact table.

| Dimension key (1) | Sales key (*) | Reporting use |
|---|---|---|
| `HMCalendar[Date]` | `HMsales[TransactionDate]` | Sales by year and month |
| `HMStores[StoreID]` | `HMsales[StoreID]` | Store rankings and profitability drill-through |
| `HMChannel[ChannelKey]` | `HMsales[ChannelKey]` | Revenue by sales channel |
| `HMCustomers[CustomerKey]` | `HMsales[CustomerKey]` | Revenue by customer industry |
| `HMProducts[ProductKey]` | `HMsales[ProductKey]` | Category, subcategory, and product analysis |

## Product Dimension Preparation

In Power Query, `HMProducts` was merged with the product subcategory and category queries using left outer joins. The resulting product dimension contains 243 rows and supports the `CategoryName → SubCategoryName → ProductDescription` hierarchy. The two lookup queries are used during preparation, with their model load disabled.

## Validation

[SQL validation queries](../SQL/PowerBI_Dashboard_Validation.sql) document the checks used to reconcile report results with SQL Server.


## DAX Measures

| Measure | Calculation | Purpose |
|---|---|---|
| Total Revenue | `SUM('HMsales'[Revenue])` | Sums line-level sales revenue. |
| Total Invoices | `DISTINCTCOUNT('HMsales'[Invoice])` | Counts each invoice once, even when it contains multiple product lines. |
| Total Cost | `SUMX('HMsales', 'HMsales'[Qty] * 'HMsales'[Cost])` | Multiplies quantity by unit cost on each sales line before summing. |
| Gross Profit | `[Total Revenue] - [Total Cost]` | Calculates gross profit in the current filter context. |
| Gross Margin % | `DIVIDE([Gross Profit], [Total Revenue])` | Calculates the margin from aggregate profit and revenue at each report level. |
| Share of Store Revenue % | `DIVIDE([Total Revenue], CALCULATE([Total Revenue], REMOVEFILTERS('HMProducts')))` | Compares the current product group with store revenue while retaining the store and year filters. |
| Share of Parent Revenue % | Uses `ISINSCOPE` to identify the hierarchy level and `REMOVEFILTERS` to calculate the parent denominator. | Shows subcategory revenue as a share of its category and product revenue as a share of its subcategory. Category and grand total rows are blank. |
| Store Detail Context | Uses `SELECTEDVALUE` to display the active store and year. | Makes the drill-through filters visible on the detail page. |
| Store Profitability Insight | Uses `SUMMARIZE` and `ADDCOLUMNS` to calculate revenue and margin by subcategory, then `TOPN` to identify the revenue leader. | Generates a sentence comparing the leading subcategory’s gross margin with the store’s overall margin. |

## Drill-through Validation Results

Section 12 of the [SQL validation script](../SQL/PowerBI_Dashboard_Validation.sql)
reproduces both revenue-share percentages for store NT780 in 2007.

| Subcategory | Share of store revenue | Share of Industrial revenue |
|---|---:|---:|
| OilRigs | 37.04% | 93.96% |
| ForkLifts | 2.38% | 6.04% |

Section 13 reproduces the figures shown in both Dynamic Key Insight examples.

| Store | Year | Top subcategory | Share of store revenue | Subcategory gross margin | Store gross margin |
|---|---:|---|---:|---:|---:|
| NT780 | 2007 | OilRigs | 37.04% | 8.86% | 13.82% |
| IT566 | 2008 | OilRigs | 19.59% | 15.53% | 16.87% |

The report was also tested in Power BI Desktop. The drill-through button
transferred the selected store and year to the detail page. Selecting a
matrix row did not change the store-wide Key Insight.
