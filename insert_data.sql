"""
eda.py
======
Exploratory Data Analysis — generates summary statistics and
matplotlib/seaborn charts saved to the output/ folder.
Run data_cleaning.py first to produce cleaned_data.csv.
"""

import pandas as pd
import numpy as np
import matplotlib
matplotlib.use("Agg")   # headless
import matplotlib.pyplot as plt
import matplotlib.ticker as mticker
import seaborn as sns
import os

# ── Paths ────────────────────────────────────────────────────
BASE_DIR   = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUTPUT_DIR = os.path.join(BASE_DIR, "output")
os.makedirs(OUTPUT_DIR, exist_ok=True)

PALETTE = ["#4F46E5", "#7C3AED", "#A78BFA", "#C4B5FD", "#DDD6FE"]
sns.set_theme(style="whitegrid", palette=PALETTE)


def load():
    path = os.path.join(OUTPUT_DIR, "cleaned_data.csv")
    df = pd.read_csv(path, parse_dates=["order_date", "registration_date"])
    return df[df["order_status"] == "Delivered"].copy()


# ── 1. Monthly Revenue ───────────────────────────────────────
def plot_monthly_revenue(df):
    monthly = (df.groupby(["order_year", "order_month"])
                 .agg(revenue=("line_revenue", "sum"),
                      orders=("order_id", "nunique"))
                 .reset_index()
                 .sort_values(["order_year", "order_month"]))
    monthly["label"] = monthly["order_year"].astype(str) + "-" + \
                       monthly["order_month"].astype(str).str.zfill(2)

    fig, ax1 = plt.subplots(figsize=(14, 5))
    ax2 = ax1.twinx()
    ax1.bar(monthly["label"], monthly["revenue"] / 1000, color="#4F46E5", alpha=0.85, label="Revenue (₹K)")
    ax2.plot(monthly["label"], monthly["orders"], color="#F59E0B", marker="o", linewidth=2, label="Orders")
    ax1.set_xlabel("Month")
    ax1.set_ylabel("Revenue (₹ Thousands)")
    ax2.set_ylabel("Order Count")
    ax1.tick_params(axis="x", rotation=45)
    ax1.yaxis.set_major_formatter(mticker.FuncFormatter(lambda x, _: f"₹{x:.0f}K"))
    lines1, labels1 = ax1.get_legend_handles_labels()
    lines2, labels2 = ax2.get_legend_handles_labels()
    ax1.legend(lines1 + lines2, labels1 + labels2, loc="upper left")
    plt.title("Monthly Revenue & Order Volume", fontsize=14, fontweight="bold")
    plt.tight_layout()
    plt.savefig(os.path.join(OUTPUT_DIR, "monthly_revenue.png"), dpi=150)
    plt.close()
    print("  ✅ monthly_revenue.png")

    # Also save the underlying data
    monthly.to_csv(os.path.join(OUTPUT_DIR, "monthly_sales.csv"), index=False)
    print("  ✅ monthly_sales.csv")


# ── 2. Revenue by Category ───────────────────────────────────
def plot_category_revenue(df):
    cat = (df.groupby("category")["line_revenue"].sum()
             .sort_values(ascending=True))
    fig, ax = plt.subplots(figsize=(8, 6))
    bars = ax.barh(cat.index, cat.values / 1000, color=PALETTE * 3)
    ax.set_xlabel("Revenue (₹ Thousands)")
    ax.xaxis.set_major_formatter(mticker.FuncFormatter(lambda x, _: f"₹{x:.0f}K"))
    for bar, val in zip(bars, cat.values):
        ax.text(bar.get_width() + 1, bar.get_y() + bar.get_height() / 2,
                f"₹{val/1000:.1f}K", va="center", fontsize=9)
    plt.title("Revenue by Category", fontsize=14, fontweight="bold")
    plt.tight_layout()
    plt.savefig(os.path.join(OUTPUT_DIR, "category_revenue.png"), dpi=150)
    plt.close()
    print("  ✅ category_revenue.png")


# ── 3. Customer Loyalty Distribution ────────────────────────
def plot_loyalty_distribution(df):
    tiers = df.drop_duplicates("customer_id")["loyalty_tier"].value_counts()
    order = ["Platinum", "Gold", "Silver", "Bronze"]
    tiers = tiers.reindex([t for t in order if t in tiers.index])
    colors = ["#F59E0B", "#EAB308", "#94A3B8", "#CD7F32"]
    fig, ax = plt.subplots(figsize=(7, 5))
    wedges, texts, autotexts = ax.pie(
        tiers.values, labels=tiers.index, colors=colors,
        autopct="%1.1f%%", startangle=140,
        wedgeprops={"edgecolor": "white", "linewidth": 2}
    )
    for t in autotexts:
        t.set_fontsize(11)
    plt.title("Customer Loyalty Tier Distribution", fontsize=14, fontweight="bold")
    plt.tight_layout()
    plt.savefig(os.path.join(OUTPUT_DIR, "loyalty_distribution.png"), dpi=150)
    plt.close()
    print("  ✅ loyalty_distribution.png")


# ── 4. Payment Method Share ──────────────────────────────────
def plot_payment_methods(df):
    pm = df.drop_duplicates("order_id")["payment_method"].value_counts()
    fig, ax = plt.subplots(figsize=(8, 4))
    ax.bar(pm.index, pm.values, color=PALETTE)
    ax.set_ylabel("Number of Orders")
    for i, (idx, val) in enumerate(pm.items()):
        ax.text(i, val + 0.5, str(val), ha="center", fontsize=10)
    plt.title("Payment Method Preference", fontsize=14, fontweight="bold")
    plt.tight_layout()
    plt.savefig(os.path.join(OUTPUT_DIR, "payment_methods.png"), dpi=150)
    plt.close()
    print("  ✅ payment_methods.png")


# ── 5. Top Products ──────────────────────────────────────────
def plot_top_products(df):
    prod = (df.groupby("product_name")["line_revenue"].sum()
              .sort_values(ascending=False)
              .head(10))
    fig, ax = plt.subplots(figsize=(10, 6))
    ax.barh(prod.index[::-1], prod.values[::-1] / 1000, color="#4F46E5")
    ax.set_xlabel("Revenue (₹ Thousands)")
    ax.xaxis.set_major_formatter(mticker.FuncFormatter(lambda x, _: f"₹{x:.0f}K"))
    plt.title("Top 10 Products by Revenue", fontsize=14, fontweight="bold")
    plt.tight_layout()
    plt.savefig(os.path.join(OUTPUT_DIR, "top_products.png"), dpi=150)
    plt.close()
    print("  ✅ top_products.png")


# ── 6. Summary Insights ──────────────────────────────────────
def write_insights(df):
    total_rev    = df["line_revenue"].sum()
    total_orders = df["order_id"].nunique()
    aov          = total_rev / total_orders
    total_profit = df["line_profit"].sum() if "line_profit" in df.columns else 0
    top_cat      = df.groupby("category")["line_revenue"].sum().idxmax()
    top_prod     = df.groupby("product_name")["line_revenue"].sum().idxmax()
    top_state    = df.groupby("state")["line_revenue"].sum().idxmax()

    insights = f"""
============================================================
  ECOMMERCE ANALYTICS DASHBOARD — KEY INSIGHTS
============================================================

📦 OVERALL PERFORMANCE
  Total Revenue      : ₹{total_rev:,.0f}
  Total Orders       : {total_orders:,}
  Avg. Order Value   : ₹{aov:,.2f}
  Total Gross Profit : ₹{total_profit:,.0f}

🏆 TOP PERFORMERS
  Best Category      : {top_cat}
  Best-selling Product: {top_prod}
  Top State by Revenue: {top_state}

👥 CUSTOMER BREAKDOWN
  Unique Customers   : {df['customer_id'].nunique()}
  Repeat Buyers      : {(df.groupby('customer_id')['order_id'].nunique() > 1).sum()}

💳 PAYMENT SPLIT
{df.drop_duplicates('order_id')['payment_method'].value_counts().to_string()}

📊 STATUS BREAKDOWN
{df.drop_duplicates('order_id')['order_status'].value_counts().to_string() if 'order_status' in df.columns else 'N/A'}
============================================================
"""
    path = os.path.join(OUTPUT_DIR, "insights.txt")
    with open(path, "w", encoding="utf-8") as f:
        f.write(insights)
    print(f"  ✅ insights.txt")
    print(insights)


def main():
    print("Loading cleaned data …")
    df = load()
    print(f"  Rows: {len(df):,}")

    print("\nGenerating charts …")
    plot_monthly_revenue(df)
    plot_category_revenue(df)
    plot_loyalty_distribution(df)
    plot_payment_methods(df)
    plot_top_products(df)
    write_insights(df)
    print("\n✅  EDA complete. All outputs saved to output/")


if __name__ == "__main__":
    main()
