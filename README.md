"""
data_cleaning.py
================
Loads raw CSVs, performs data-quality checks, cleans the data,
and exports a single cleaned CSV for downstream analysis.
"""

import pandas as pd
import numpy as np
import os

# ── Paths ────────────────────────────────────────────────────
BASE_DIR    = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR    = os.path.join(BASE_DIR, "data")
OUTPUT_DIR  = os.path.join(BASE_DIR, "output")
os.makedirs(OUTPUT_DIR, exist_ok=True)


def load_data():
    """Load all four CSVs and parse date columns."""
    customers   = pd.read_csv(os.path.join(DATA_DIR, "customers.csv"),
                               parse_dates=["registration_date"])
    products    = pd.read_csv(os.path.join(DATA_DIR, "products.csv"))
    orders      = pd.read_csv(os.path.join(DATA_DIR, "orders.csv"),
                               parse_dates=["order_date"])
    order_items = pd.read_csv(os.path.join(DATA_DIR, "order_items.csv"))
    return customers, products, orders, order_items


def check_quality(df: pd.DataFrame, name: str):
    """Print a quick quality summary for a DataFrame."""
    print(f"\n{'='*50}")
    print(f" Quality Report: {name}")
    print(f"{'='*50}")
    print(f"  Rows            : {len(df):,}")
    print(f"  Columns         : {df.shape[1]}")
    print(f"  Duplicate rows  : {df.duplicated().sum()}")
    missing = df.isnull().sum()
    missing = missing[missing > 0]
    if missing.empty:
        print("  Missing values  : None")
    else:
        print("  Missing values  :")
        for col, cnt in missing.items():
            print(f"    {col}: {cnt}")


def clean_customers(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    # Normalise text columns
    for col in ["first_name", "last_name", "city", "state", "country"]:
        df[col] = df[col].str.strip().str.title()
    df["email"] = df["email"].str.strip().str.lower()
    # Validate age
    df.loc[(df["age"] < 18) | (df["age"] > 100), "age"] = np.nan
    # Deduplicate on customer_id
    df = df.drop_duplicates(subset="customer_id", keep="first")
    return df


def clean_products(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    for col in ["product_name", "category", "sub_category", "brand", "supplier"]:
        df[col] = df[col].str.strip()
    # Sanity-check: cost must be < price
    invalid = df["cost_price"] >= df["price"]
    if invalid.any():
        print(f"  ⚠  {invalid.sum()} products with cost ≥ price — flagged.")
        df.loc[invalid, "cost_price"] = np.nan
    df["margin_pct"] = ((df["price"] - df["cost_price"]) / df["price"] * 100).round(2)
    return df


def clean_orders(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    df["order_status"]    = df["order_status"].str.strip()
    df["payment_method"]  = df["payment_method"].str.strip()
    df["shipping_method"] = df["shipping_method"].str.strip()
    # Remove future dates
    today = pd.Timestamp("today").normalize()
    df = df[df["order_date"] <= today]
    # Extract time features
    df["order_year"]  = df["order_date"].dt.year
    df["order_month"] = df["order_date"].dt.month
    df["order_quarter"] = df["order_date"].dt.quarter
    df["order_month_name"] = df["order_date"].dt.strftime("%b")
    return df


def clean_order_items(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    # Remove zero-quantity rows
    df = df[df["quantity"] > 0]
    # Clip discount to [0, 100]
    df["discount_pct"] = df["discount_pct"].clip(0, 100)
    # Compute line-level revenue
    df["line_revenue"] = (df["quantity"] * df["unit_price"] * (1 - df["discount_pct"] / 100)).round(2)
    return df


def build_master(customers, products, orders, order_items) -> pd.DataFrame:
    """Join all tables into a single flat fact table."""
    master = (
        order_items
        .merge(orders,    on="order_id",   how="left")
        .merge(products,  on="product_id", how="left")
        .merge(customers, on="customer_id", how="left")
    )
    # Compute cost and profit per line
    master["line_cost"]   = (master["quantity"] * master["cost_price"]).round(2)
    master["line_profit"] = (master["line_revenue"] - master["line_cost"]).round(2)
    return master


def main():
    print("Loading data …")
    customers, products, orders, order_items = load_data()

    # Quality checks
    for name, df in [("customers", customers), ("products", products),
                     ("orders", orders), ("order_items", order_items)]:
        check_quality(df, name)

    print("\nCleaning data …")
    customers   = clean_customers(customers)
    products    = clean_products(products)
    orders      = clean_orders(orders)
    order_items = clean_order_items(order_items)

    print("Building master table …")
    master = build_master(customers, products, orders, order_items)

    out_path = os.path.join(OUTPUT_DIR, "cleaned_data.csv")
    master.to_csv(out_path, index=False)
    print(f"\n✅  cleaned_data.csv saved → {out_path}")
    print(f"   Rows: {len(master):,}  |  Columns: {master.shape[1]}")


if __name__ == "__main__":
    main()
