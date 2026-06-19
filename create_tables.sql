The Ecommerce_Dashboard.pbix file is a Power BI Desktop report.

To build it:
1. Open Power BI Desktop (free download from Microsoft).
2. Click "Get Data" → "Text/CSV" and import all CSVs from the output/ folder.
3. In Model View, set up these relationships (all Many-to-One):
     fact_sales[order_date]   → dim_date[date]
     fact_sales[product_id]   → dim_products[product_id]
     fact_sales[customer_id]  → dim_customers[customer_id]
4. Build 4 report pages:
     Page 1 – Executive Overview  (KPI cards + monthly trend line chart)
     Page 2 – Product Performance (bar chart top products + category donut)
     Page 3 – Customer Insights   (loyalty pie + CLV table + age group bar)
     Page 4 – Geographic Analysis (map visual + state bar chart)
5. Apply a theme with colours #4F46E5 (indigo) and #F59E0B (amber).
6. Save as Ecommerce_Dashboard.pbix.
