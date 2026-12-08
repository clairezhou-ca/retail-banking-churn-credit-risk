# Retail Banking Customer Churn & Credit Risk Analytics

![Tableau](https://img.shields.io/badge/Tableau-Public-E97627?style=flat&logo=tableau&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-PostgreSQL-336791?style=flat&logo=postgresql&logoColor=white)
![Domain](https://img.shields.io/badge/Domain-Retail_Banking_%26_Credit_Risk-0F172A)

🔗 **[Interact with the Live Tableau Public Dashboard Here](https://public.tableau.com/views/RetailBankingCustomerChurnCreditRiskAnalytics/1_ExecutiveOverview?:language=en-US)**

---

## 📌 Executive Summary
This project analyzes a portfolio of **10,000 retail banking customers** across France, Germany, and Spain to uncover drivers of customer churn, quantify capital exposure (**AUM at Risk**), and evaluate the P&L economics of targeted retention campaigns.

Rather than relying solely on headcount churn, this analysis introduces **Balance-Weighted Churn**, **Net Interest Income (NII) Loss**, and a **Breakeven Retention ROI Simulator** designed for Retail Banking Strategy and Relationship Management teams.

### Key Portfolio Metrics
* **Total Customers:** 10,000
* **Overall Headcount Churn Rate:** 20.4% (vs. 15.0% regional target benchmark)
* **Total AUM at Risk (Churned Deposits):** $185.6M
* **Estimated Annual NII Loss (at 2.0% NIM):** $3.7M

---

## 💡 4 Core Business Insights

1. **Counter-Intuitive Over-Bundling Risk ("Product Sweet Spot"):**
   * Holding **2 products** is the retention sweet spot (**7.6% churn**).
   * However, churn spikes dramatically to **82.7% (3 products)** and **100.0% (4 products)**, indicating severe over-bundling friction or punitive fee structures rather than healthy cross-sell stickiness.
2. **Headcount Churn vs. Capital Exposure (AUM at Risk):**
   * France and Spain contain high volumes of zero-balance accounts, causing **Balance-Weighted Churn** to diverge significantly from headcount churn.
   * **Germany** presents the highest dual risk, combining elevated churn rates with large average deposit balances.
3. **High-Impact Demographic Vulnerability:**
   * While `60+ Inactive` accounts show the highest percentage churn (**85.6%**), the largest financial bleed comes from **`45–59 Inactive` ($51.6M AUM lost)** and **`30–44 Inactive` ($50.1M AUM lost)**.
4. **Retention P&L & Breakeven Economics:**
   * Isolating **477 retained high-priority accounts** (High-Balance Inactive & Over-Bundled segments) reveals **$58.5M in vulnerable AUM**.
   * Assuming a $250 retention offer per client and a 2.0% Net Interest Margin, the campaign hits its **breakeven point at ~10.2% retention** (preserving ~$5.8M AUM and ~$117K annual NII). Achieving a 15%+ retention rate or prioritizing the top balance deciles yields strong positive net ROI.

---

## 🛠️ Technical Architecture (SQL + Tableau)

### 1. SQL Data Modeling & Engineering (`churn_analysis.sql`)
* **Star Schema Normalization:** Transformed flat transactional data into a 3-table relational model (`dim_customers`, `fact_accounts`, `dim_country_benchmark`) to support multi-table `JOIN` logic and regional P&L benchmarking.
* **Data Quality Audit:** Flagged extreme low-value outliers in `estimated_salary` (`salary_anomaly_flag`) prior to downstream modeling.
* **Advanced SQL Techniques:** Applied `CASE WHEN` for Age, Balance, and Credit Score tiering; utilized **CTEs** and **Window Functions** (`RANK() OVER (PARTITION BY country ORDER BY balance DESC)`) to rank top high-value clients for immediate RM outreach.

### 2. Interactive Tableau Dashboard (2 Pages)

#### Page 1: Executive Overview
*Portfolio KPIs, Headcount vs. AUM-Weighted Churn by Country (with 15% benchmark reference line), Product Holding Dual-Axis Chart, and Age × Activity Risk Heatmap.*

![Executive Overview](dashboard_page1_overview.png)

#### Page 2: High-Risk Targeting & Retention ROI Simulator
*Retained High-Priority Pool P&L Simulation, Balance × Credit Tier Matrix, and Sortable Actionable RM Outreach List with cross-filtering.*

![High-Risk Targeting & ROI](dashboard_page2_targeting_roi.png)

---

## 📂 Repository Contents
* `churn_analysis.sql` – End-to-end SQL scripts (schema creation, data quality audit, CTEs, window functions, and Tableau-ready export view).
* `dashboard_page1_overview.png` – Snapshot of Page 1 (Executive Overview).
* `dashboard_page2_targeting_roi.png` – Snapshot of Page 2 (High-Risk Targeting & ROI).
