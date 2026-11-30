# Source Data

## Data Availability

This project uses dummy data for practice. The data does not represent actual sales transactions. The nine CSV files in this folder can be imported into Microsoft SQL Server to reproduce the analysis.

## Source Tables

- `HMSales`
- `HMCalendar`
- `HMChannel`
- `HMCustomers`
- `HMProductCategory`
- `HMProductSubCategory`
- `HMProducts`
- `HMStores`
- `Countries by Continents`

## Import Notes

- Use the first row of each CSV as the column headers.
- Create the destination tables using the SQL Server table names listed above.
- See the [data dictionary](../docs/01_Data_Dictionary.md) for table structure, column definitions, and relationships.
- The original import did not define primary-key or foreign-key constraints. Candidate keys and relationships were validated with SQL during data profiling and exploration.

## Reproduction Workflow

1. Download the nine CSV files from this folder.
2. Import each CSV into SQL Server using the destination table names listed above.
3. Run `SQL/02_Data_Profiling.sql` on the imported tables.
4. Run `SQL/03_Data_Cleaning.sql` once on the original imported tables.
5. Run `SQL/02_Data_Profiling.sql` again to validate the cleaned data.
6. Run the `SQL/04_*` analysis scripts in numerical order.