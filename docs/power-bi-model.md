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
