USE bank_churn_project;

SELECT 
    COUNT(*) AS total_rows,
    COUNT(DISTINCT customer_id) AS unique_customers,
    SUM(CASE WHEN credit_score IS NULL OR balance IS NULL OR age IS NULL THEN 1 ELSE 0 END) AS null_count,
    SUM(CASE WHEN balance = 0 THEN 1 ELSE 0 END) AS zero_balance_accounts,
    SUM(CASE WHEN estimated_salary < 1000 THEN 1 ELSE 0 END) AS low_salary_outliers,
    SUM(CASE WHEN age > 80 THEN 1 ELSE 0 END) AS age_over_80
FROM raw_bank_churn;

DROP TABLE IF EXISTS fact_accounts;
DROP TABLE IF EXISTS dim_customers;
DROP TABLE IF EXISTS dim_country_benchmark;


CREATE TABLE dim_customers (
    customer_id BIGINT PRIMARY KEY,
    country VARCHAR(50),
    gender VARCHAR(20),
    age INT,
    age_group VARCHAR(20),
    estimated_salary DECIMAL(15, 2),
    salary_anomaly_flag TINYINT
);


CREATE TABLE fact_accounts (
    customer_id BIGINT PRIMARY KEY,
    tenure INT,
    credit_score INT,
    credit_tier VARCHAR(20),
    balance DECIMAL(15, 2),
    balance_tier VARCHAR(30),
    products_number INT,
    credit_card TINYINT,
    active_member TINYINT,
    churn TINYINT
);

CREATE TABLE dim_country_benchmark (
    country VARCHAR(50) PRIMARY KEY,
    target_churn_rate_pct DECIMAL(5, 2),
    assumed_nim_rate DECIMAL(5, 4),        
    retention_offer_cost DECIMAL(10, 2)    
);

INSERT INTO dim_country_benchmark VALUES
('France',  15.00, 0.0200, 250.00),
('Spain',   15.00, 0.0200, 250.00),
('Germany', 20.00, 0.0200, 250.00);


INSERT INTO dim_customers
SELECT 
    customer_id,
    country,
    gender,
    age,
    CASE 
        WHEN age < 30 THEN '1. Under 30'
        WHEN age BETWEEN 30 AND 44 THEN '2. 30-44'
        WHEN age BETWEEN 45 AND 59 THEN '3. 45-59'
        ELSE '4. 60+'
    END AS age_group,
    estimated_salary,
    CASE WHEN estimated_salary < 1000 THEN 1 ELSE 0 END AS salary_anomaly_flag
FROM raw_bank_churn;


INSERT INTO fact_accounts
SELECT 
    customer_id,
    tenure,
    credit_score,
    CASE 
        WHEN credit_score >= 750 THEN '1. Excellent (750+)'
        WHEN credit_score BETWEEN 650 AND 749 THEN '2. Good (650-749)'
        WHEN credit_score BETWEEN 550 AND 649 THEN '3. Fair (550-649)'
        ELSE '4. Poor (<550)'
    END AS credit_tier,
    balance,
    CASE 
        WHEN balance = 0 THEN '1. Zero Balance ($0)'
        WHEN balance > 0 AND balance < 75000 THEN '2. Low (<$75k)'
        WHEN balance BETWEEN 75000 AND 125000 THEN '3. Mid ($75k-$125k)'
        ELSE '4. High Value (>$125k)'
    END AS balance_tier,
    products_number,
    credit_card,
    active_member,
    churn
FROM raw_bank_churn;

WITH country_summary AS (
    SELECT 
        c.country,
        b.target_churn_rate_pct,
        COUNT(*) AS total_customers,
        SUM(a.churn) AS churned_customers,
        ROUND(AVG(a.churn) * 100, 2) AS actual_churn_rate_pct,
        ROUND(SUM(a.balance), 2) AS total_aum,
        ROUND(SUM(CASE WHEN a.churn = 1 THEN a.balance ELSE 0 END), 2) AS aum_at_risk,
        ROUND(SUM(CASE WHEN a.churn = 1 THEN a.balance * b.assumed_nim_rate ELSE 0 END), 2) AS est_annual_nii_loss
    FROM dim_customers c
    JOIN fact_accounts a ON c.customer_id = a.customer_id
    JOIN dim_country_benchmark b ON c.country = b.country
    GROUP BY c.country, b.target_churn_rate_pct
)
SELECT 
    country,
    total_customers,
    churned_customers,
    actual_churn_rate_pct,
    target_churn_rate_pct,
    ROUND(actual_churn_rate_pct - target_churn_rate_pct, 2) AS variance_vs_target,
    total_aum,
    aum_at_risk,
    ROUND(aum_at_risk * 100.0 / NULLIF(SUM(aum_at_risk) OVER (), 0), 2) AS share_of_total_aum_risk_pct,
    est_annual_nii_loss
FROM country_summary
ORDER BY aum_at_risk DESC;



SELECT 
    a.products_number,
    COUNT(*) AS customer_count,
    ROUND(AVG(a.churn) * 100, 2) AS churn_rate_pct,
    ROUND(AVG(a.balance), 2) AS avg_balance,
    ROUND(SUM(CASE WHEN a.churn = 1 THEN a.balance ELSE 0 END), 2) AS aum_at_risk
FROM fact_accounts a
GROUP BY a.products_number
ORDER BY a.products_number;


WITH segment_risk AS (
    SELECT 
        c.country,
        c.age_group,
        CASE WHEN a.active_member = 1 THEN 'Active' ELSE 'Inactive' END AS member_status,
        COUNT(*) AS segment_size,
        ROUND(AVG(a.churn) * 100, 2) AS churn_rate_pct,
        ROUND(SUM(CASE WHEN a.churn = 1 THEN a.balance ELSE 0 END), 2) AS aum_at_risk
    FROM dim_customers c
    JOIN fact_accounts a ON c.customer_id = a.customer_id
    GROUP BY c.country, c.age_group, a.active_member
    HAVING COUNT(*) >= 20
)
SELECT 
    country,
    age_group,
    member_status,
    segment_size,
    churn_rate_pct,
    aum_at_risk,
    DENSE_RANK() OVER (PARTITION BY country ORDER BY churn_rate_pct DESC) AS risk_rank_in_country
FROM segment_risk
ORDER BY country, risk_rank_in_country;


SELECT 
    c.country,
    COUNT(*) AS target_at_risk_accounts,
    ROUND(SUM(a.balance), 2) AS target_aum_pool,
    ROUND(COUNT(*) * b.retention_offer_cost, 2) AS total_campaign_cost,
    ROUND(SUM(a.balance * b.assumed_nim_rate) * 0.20, 2) AS projected_saved_nii_at_20pct,
    ROUND(
        (SUM(a.balance * b.assumed_nim_rate) * 0.20 - COUNT(*) * b.retention_offer_cost) 
        / NULLIF(COUNT(*) * b.retention_offer_cost, 0) * 100, 2
    ) AS projected_roi_pct
FROM dim_customers c
JOIN fact_accounts a ON c.customer_id = a.customer_id
JOIN dim_country_benchmark b ON c.country = b.country
WHERE a.balance >= 100000 
  AND a.active_member = 0
  AND c.age >= 40
GROUP BY c.country, b.retention_offer_cost;

CREATE OR REPLACE VIEW vw_tableau_churn_master AS
SELECT 
    c.customer_id,
    c.country,
    c.gender,
    c.age,
    c.age_group,
    a.tenure,
    a.credit_score,
    a.credit_tier,
    a.balance,
    a.balance_tier,
    a.products_number,
    CASE WHEN a.credit_card = 1 THEN 'Yes' ELSE 'No' END AS has_credit_card,
    CASE WHEN a.active_member = 1 THEN 'Active' ELSE 'Inactive' END AS member_status,
    c.estimated_salary,
    c.salary_anomaly_flag,
    a.churn,
    CASE WHEN a.churn = 1 THEN 'Churned' ELSE 'Retained' END AS churn_status,
    ROUND(a.balance * b.assumed_nim_rate, 2) AS est_annual_nii,
    CASE WHEN a.churn = 1 THEN ROUND(a.balance * b.assumed_nim_rate, 2) ELSE 0 END AS est_annual_nii_loss,
    b.target_churn_rate_pct,
    b.retention_offer_cost,
   
    RANK() OVER (PARTITION BY c.country ORDER BY a.balance DESC) AS country_balance_rank,
    CASE 
        WHEN a.balance >= 100000 AND a.active_member = 0 AND c.age >= 40 THEN 'High Priority (High Bal + Inactive)'
        WHEN a.products_number >= 3 THEN 'High Priority (Over-Bundled 3+ Prod)'
        WHEN a.balance = 0 THEN 'Low Revenue Impact (Zero Balance)'
        ELSE 'Standard Monitoring'
    END AS retention_priority_tier
FROM dim_customers c
JOIN fact_accounts a ON c.customer_id = a.customer_id
JOIN dim_country_benchmark b ON c.country = b.country;


SELECT * FROM bank_churn_project.vw_tableau_churn_master;