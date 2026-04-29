# Guardian Credit Union — Power BI Analytics Dashboard

> End-to-end BI solution for a credit union tracking member growth, deposit trends, loan originations, and charge-off risk across four Alabama branches.

![Dashboard Preview](screenshots/guardian_bi_dashboard.png)

---

## Overview

This project delivers an interactive Power BI dashboard for Guardian Credit Union, transforming raw transactional data into actionable executive and branch-level insights. The report surfaces key financial health KPIs across a configurable date range with branch-level filtering and charge-off risk analysis.

**Live KPIs tracked:**

| Metric | Demo Value |
|---|---|
| Total Deposits | $16.25M |
| New Members | 329 |
| Account Count | 400 |
| Deposits MoM% | 0.1% |
| ChargeOff Rate | 1.4% |
| Loan Originations | $2.76M |
| ChargeOff Amount | $38.28K |

---

## Dashboard Features

- **Trend Analysis** — Deposits, ChargeOff Amount, and New Members over time by YearMonth
- **Branch Comparison** — Deposits and growth broken down across Prattville, Millbrook, Wetumpka, and Montgomery branches
- **ChargeOff Risk** — ChargeOffs by reason (e.g. future-dated records), amount distribution, and rate tracking
- **Risk vs. Growth Scatter** — Loan Originations vs. ChargeOff Rate bubble chart for branch-level risk/growth tradeoff analysis
- **Interactive Filters** — BranchName slicer + date range slider with full cross-filtering
- **Drill-Through** — Cross-report drill-through enabled on key visuals

---

## Tech Stack

| Layer | Tool |
|---|---|
| Data Source | Excel / CSV flat files |
| Data Prep | SQL (staging views, flagging logic) |
| ETL | Power Query (M language) |
| Modeling | Power BI star schema |
| Calculations | DAX (measures, time intelligence, KPI logic) |
| Visualization | Power BI Desktop |

---

## Data Model

Star schema with the following tables:

```
FactChargeOffs       — Cleaned charge-off transactions (derived from Stg_ChargeOffs)
Loans                — 300 loan records (Credit Card, Auto, Mortgage, Personal)
ShareAccounts        — Member deposit/share accounts
Account_Metrics      — Monthly account-level balances (as_of_dt, open_share_balance)
Stg_ChargeOffs       — Raw charge-off staging with LoanChargeOffAmount + ShareChargeOffAmount
DimBranch            — 4 branches: Prattville, Millbrook, Wetumpka, Montgomery
DimMember            — Member dimension with Segment (Student, SmallBiz, Retiree, Family)
Calendar             — Date dimension (Date, Year, Month, YearMonth)
Measures_Table       — Disconnected table housing all DAX measures
```

### Schema Overview

```
DimBranch ──┬── ShareAccounts ── Account_Metrics
            ├── Loans
            ├── DimMember
            └── Stg_ChargeOffs → FactChargeOffs

Calendar ────── (all fact tables via date keys)
```

---

## Repository Structure

```
guardian-credit-union-bi/
│
├── README.md
├── .gitignore
│
├── screenshots/
│   └── guardian_bi_dashboard.png
│
├── data/
│   └── sample/                   # Anonymized sample rows (7 CSV files)
│       ├── Calendar.csv
│       ├── DimBranch.csv
│       ├── DimMember.csv
│       ├── ShareAccounts.csv
│       ├── Account_Metrics.csv
│       ├── Loans.csv
│       └── Stg_ChargeOffs.csv
│
├── sql/
│   └── data_prep.sql             # Staging views, bad record flagging, fact layer
│
└── dax/
    └── measures.dax              # Full measure library with inline comments
```

> **Note:** The `.pbix` file is not included due to GitHub's 100MB limit and data sensitivity. Sample CSVs contain anonymized demo data only.

---

## Key DAX Measures (Samples)

```dax
-- Total Deposits (sum of monthly balances from Account_Metrics)
Total Deposits =
SUM(Account_Metrics[open_share_balance])

-- ChargeOff Rate
ChargeOff Rate =
DIVIDE([Total ChargeOff Amount], [Total Deposits], 0)

-- Deposits MoM %
Deposits MoM % =
VAR CurrentMonth = [Total Deposits]
VAR PrevMonth    = CALCULATE([Total Deposits], DATEADD(Calendar[Date], -1, MONTH))
RETURN DIVIDE(CurrentMonth - PrevMonth, PrevMonth, 0)
```

See [`dax/measures.dax`](dax/measures.dax) for the full measure library.

---

## SQL Staging Logic (Sample)

```sql
-- Flag future-dated and invalid charge-off records
SELECT
    LoanID,
    ChargeOffDate,
    LoanChargeOffAmount,
    ShareChargeOffAmount,
    LoanChargeOffAmount + ShareChargeOffAmount AS TotalChargeOff,
    CASE
        WHEN ChargeOffDate > GETDATE() THEN 'Future Date'
        WHEN LoanChargeOffAmount <= 0
         AND ShareChargeOffAmount <= 0  THEN 'Invalid Amount'
        ELSE 'Valid'
    END AS RecordStatus
FROM Stg_ChargeOffs
```

See [`sql/data_prep.sql`](sql/data_prep.sql) for full staging views.

---

## Skills Demonstrated

- Star schema data modeling in Power BI
- DAX time intelligence: `DATEADD`, `SAMEPERIODLASTYEAR`, `TOTALYTD`, `DIVIDE`
- Power Query ETL from flat-file CSV sources to clean fact/dim tables
- KPI card design with conditional formatting (green/red thresholds)
- Charge-off bad-record identification and isolation pipeline
- Cross-report drill-through and dynamic branch/date slicers
- Risk segmentation via scatter plot (Loan Originations vs. ChargeOff Rate)

---

## About

Portfolio project demonstrating end-to-end BI development in the financial services domain — from raw CSV ingestion through SQL staging, Power Query transformation, DAX modeling, and executive dashboard delivery.

**Author:** Tejas Bhanushali
**Tools:** Power BI Desktop, SQL, Power Query, Excel
**Domain:** Financial Services / Credit Union Analytics  
**LinkedIn:** [linkedin.com/in/tejasbhanushali](https://linkedin.com/in/tejasbhanushali)
