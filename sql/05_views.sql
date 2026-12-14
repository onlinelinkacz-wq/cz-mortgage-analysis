-- Views for the dashboard
DROP VIEW IF EXISTS v_monthly, v_rate_lag, v_affordability;

-- 1. Monthly rates and demand
CREATE VIEW v_monthly AS
SELECT
    m.month,
    m.repo_rate,
    m.mortgage_rate,
    r.pribor_1y,
    r.bond_5y,
    m.mortgage_rate - m.repo_rate AS spread,
    ROUND(m.volume_mln / 1000, 2) AS volume_bln,
    CASE WHEN ROW_NUMBER() OVER w >= 12 THEN
        ROUND(SUM(m.volume_mln) OVER (
            ORDER BY m.month
            ROWS BETWEEN 11 PRECEDING AND CURRENT ROW
        ) / 1000, 1)
    END AS volume_12m_bln,
    ROUND(100 * (m.volume_mln / LAG(m.volume_mln, 12) OVER w - 1), 1) AS volume_yoy_pct
FROM monthly AS m
JOIN rates_long AS r USING (month)
WINDOW w AS (ORDER BY m.month);

-- 2. Correlation between market rates and mortgage rates by lag
CREATE VIEW v_rate_lag AS
WITH changes AS (
    SELECT
        month,
        mortgage_rate - LAG(mortgage_rate) OVER w AS d_mortgage,
        repo_rate     - LAG(repo_rate)     OVER w AS d_repo,
        pribor_1y     - LAG(pribor_1y)     OVER w AS d_pribor,
        bond_5y       - LAG(bond_5y)       OVER w AS d_bond
    FROM v_monthly
    WINDOW w AS (ORDER BY month)
)
SELECT
    lag_months,
    ROUND(CORR(a.d_mortgage, b.d_repo)::numeric, 2)   AS repo,
    ROUND(CORR(a.d_mortgage, b.d_pribor)::numeric, 2) AS pribor_1y,
    ROUND(CORR(a.d_mortgage, b.d_bond)::numeric, 2)   AS bond_5y
FROM generate_series(0, 6) AS lag_months
JOIN changes AS a ON TRUE
JOIN changes AS b ON b.month = a.month - lag_months * INTERVAL '1 month'
GROUP BY lag_months;

-- 3. Share of the average gross wage spent on a mortgage payment
-- Assumptions: 60 m2 flat, 80% loan, 30 years (360 payments)
CREATE VIEW v_affordability AS
WITH rates AS (
    SELECT
        EXTRACT(YEAR FROM month)::int AS year,
        AVG(mortgage_rate) / 100 / 12 AS i
    FROM monthly
    GROUP BY 1
),
wages_yearly AS (
    SELECT
        EXTRACT(YEAR FROM quarter)::int AS year,
        AVG(avg_wage)                   AS wage
    FROM wages
    GROUP BY 1
    HAVING COUNT(*) = 4
),
inputs AS (
    SELECT
        f.year,
        f.region,
        f.price_m2 * 60 * 0.8                    AS loan,
        w.wage,
        r.i,
        (SELECT i FROM rates WHERE year = 2021)  AS i_2021
    FROM flat_prices AS f
    JOIN rates AS r USING (year)
    JOIN wages_yearly AS w USING (year)
),
payments AS (
    SELECT
        year,
        region,
        loan,
        wage,
        loan * i      / (1 - POWER(1 + i, -360))      AS payment,
        loan * i_2021 / (1 - POWER(1 + i_2021, -360)) AS payment_2021_rate
    FROM inputs
)
SELECT
    region,
    year,
    ROUND(loan)                                AS loan,
    ROUND(payment)                             AS payment,
    ROUND(wage)                                AS wage,
    ROUND(100 * payment / wage, 1)             AS share_pct,
    ROUND(100 * payment_2021_rate / wage, 1)   AS share_2021_rate_pct
FROM payments;
