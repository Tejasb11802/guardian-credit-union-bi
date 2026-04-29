-- ============================================================
-- Guardian Credit Union | SQL Data Preparation
-- Author: Tejas Bhanushali
-- Purpose: Stage, validate, and clean source CSVs before
--          Power Query ingestion into the Power BI data model
--
-- Source tables (loaded from CSV):
--   Stg_ChargeOffs  — raw charge-off records
--   Loans           — loan origination records
--   ShareAccounts   — member share/deposit accounts
--   Account_Metrics — monthly balance snapshots
--   DimMember       — member dimension
--   DimBranch       — branch dimension
-- ============================================================


-- ─────────────────────────────────────────
-- STAGING: CHARGE-OFFS
-- Flag future-dated and zero-amount records
-- ─────────────────────────────────────────

CREATE OR ALTER VIEW vw_Stg_ChargeOffs AS
SELECT
    co.LoanID,
    co.ChargeOffDate,
    co.LoanChargeOffAmount,
    co.ShareChargeOffAmount,
    co.LoanChargeOffAmount + co.ShareChargeOffAmount AS TotalChargeOff,
    CASE
        WHEN co.ChargeOffDate > GETDATE()              THEN 'Future Date'
        WHEN co.LoanChargeOffAmount <= 0
         AND co.ShareChargeOffAmount <= 0              THEN 'Invalid Amount'
        ELSE 'Valid'
    END AS RecordStatus
FROM Stg_ChargeOffs co;


-- ─────────────────────────────────────────
-- BAD CHARGE-OFFS
-- Isolated for QA / separate visual in report
-- ─────────────────────────────────────────

CREATE OR ALTER VIEW vw_Bad_ChargeOffs AS
SELECT
    LoanID,
    ChargeOffDate,
    LoanChargeOffAmount,
    ShareChargeOffAmount,
    TotalChargeOff,
    RecordStatus
FROM vw_Stg_ChargeOffs
WHERE RecordStatus != 'Valid';


-- ─────────────────────────────────────────
-- FACT: CHARGE-OFFS (clean records only)
-- Joined to Loans for branch/member context
-- ─────────────────────────────────────────

CREATE OR ALTER VIEW vw_FactChargeOffs AS
SELECT
    co.LoanID,
    l.MemberID,
    l.BranchID,
    co.ChargeOffDate,
    FORMAT(co.ChargeOffDate, 'yyyy-MM') AS YearMonth,
    co.LoanChargeOffAmount,
    co.ShareChargeOffAmount,
    co.TotalChargeOff,
    l.Product AS LoanProduct
FROM vw_Stg_ChargeOffs co
INNER JOIN Loans l ON co.LoanID = l.LoanID
WHERE co.RecordStatus = 'Valid';


-- ─────────────────────────────────────────
-- FACT: LOANS
-- 300 records | Products: Credit Card, Auto,
-- Mortgage, Personal | Status: Active, Closed
-- ─────────────────────────────────────────

CREATE OR ALTER VIEW vw_Loans AS
SELECT
    l.LoanID,
    l.MemberID,
    l.BranchID,
    l.Product,
    l.OpenDate,
    FORMAT(l.OpenDate, 'yyyy-MM') AS YearMonth,
    l.Principal,
    l.APR,
    l.Status
FROM Loans l
WHERE l.Principal > 0
  AND l.OpenDate IS NOT NULL;


-- ─────────────────────────────────────────
-- FACT: ACCOUNT METRICS
-- Monthly balance snapshots per account
-- ─────────────────────────────────────────

CREATE OR ALTER VIEW vw_Account_Metrics AS
SELECT
    am.account_number,
    am.as_of_dt,
    FORMAT(am.as_of_dt, 'yyyy-MM') AS YearMonth,
    am.open_share_balance,
    sa.MemberID,
    sa.BranchID,
    sa.Product
FROM Account_Metrics am
INNER JOIN ShareAccounts sa ON am.account_number = sa.AccountNumber
WHERE am.open_share_balance >= 0;


-- ─────────────────────────────────────────
-- FACT: SHARE ACCOUNTS (static snapshot)
-- Unique accounts with open date and branch
-- ─────────────────────────────────────────

CREATE OR ALTER VIEW vw_ShareAccounts AS
SELECT
    sa.AccountNumber,
    sa.MemberID,
    sa.BranchID,
    sa.OpenDate,
    FORMAT(sa.OpenDate, 'yyyy-MM') AS JoinYearMonth,
    sa.Product
FROM ShareAccounts sa
WHERE sa.AccountNumber IS NOT NULL;


-- ─────────────────────────────────────────
-- DIM: MEMBER
-- Segments: Student, SmallBiz, Retiree, Family
-- ─────────────────────────────────────────

CREATE OR ALTER VIEW vw_DimMember AS
SELECT
    m.MemberID,
    m.JoinDate,
    FORMAT(m.JoinDate, 'yyyy-MM') AS JoinYearMonth,
    m.BranchID,
    m.Segment
FROM DimMember m
WHERE m.MemberID IS NOT NULL;


-- ─────────────────────────────────────────
-- DIM: BRANCH
-- 4 branches in Central and River regions
-- ─────────────────────────────────────────

CREATE OR ALTER VIEW vw_DimBranch AS
SELECT
    b.BranchID,
    b.BranchName,   -- Prattville, Millbrook, Wetumpka, Montgomery
    b.Region        -- Central, River
FROM DimBranch b;


-- ─────────────────────────────────────────
-- SUMMARY: BRANCH KPI SNAPSHOT
-- Aggregated view used for executive report layer
-- ─────────────────────────────────────────

CREATE OR ALTER VIEW vw_Branch_KPI_Summary AS
SELECT
    b.BranchName,
    b.Region,
    COUNT(DISTINCT m.MemberID)              AS TotalMembers,
    COUNT(DISTINCT sa.AccountNumber)        AS AccountCount,
    SUM(am.open_share_balance)              AS TotalDeposits,
    COUNT(DISTINCT l.LoanID)                AS LoanCount,
    SUM(l.Principal)                        AS TotalLoanOriginations,
    SUM(co.TotalChargeOff)                  AS TotalChargeOffs,
    CASE
        WHEN SUM(am.open_share_balance) > 0
        THEN SUM(co.TotalChargeOff) / SUM(am.open_share_balance)
        ELSE 0
    END AS ChargeOffRate
FROM vw_DimBranch b
LEFT JOIN vw_DimMember      m  ON b.BranchID = m.BranchID
LEFT JOIN vw_ShareAccounts  sa ON b.BranchID = sa.BranchID
LEFT JOIN vw_Account_Metrics am ON b.BranchID = am.BranchID
LEFT JOIN vw_Loans           l  ON b.BranchID = l.BranchID
LEFT JOIN vw_FactChargeOffs  co ON b.BranchID = co.BranchID
GROUP BY b.BranchName, b.Region;
