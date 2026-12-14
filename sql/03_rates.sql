-- 1. How much of the CNB rate change reached mortgages
WITH periods AS (
    SELECT *
    FROM (VALUES
        ('1. Rise', DATE '2021-05-01', DATE '2022-12-01'),
        ('2. Fall', DATE '2023-11-01', DATE '2026-03-01')
    ) AS t (period, start_month, end_month)
)
SELECT
    p.period,
    p.start_month,
    p.end_month,
    e.repo_rate - s.repo_rate                   AS repo_change,
    ROUND(e.mortgage_rate - s.mortgage_rate, 2) AS mortgage_change,
    ROUND(100 * (e.mortgage_rate - s.mortgage_rate)
              / (e.repo_rate - s.repo_rate), 0) AS pass_through_pct
FROM periods AS p
JOIN monthly AS s ON s.month = p.start_month
JOIN monthly AS e ON e.month = p.end_month
ORDER BY p.period;

-- 2. Lag between market rates and mortgage rates
WITH changes AS (
    SELECT
        m.month,
        m.mortgage_rate - LAG(m.mortgage_rate) OVER w AS d_mortgage,
        m.repo_rate     - LAG(m.repo_rate)     OVER w AS d_repo,
        r.pribor_1y     - LAG(r.pribor_1y)     OVER w AS d_pribor,
        r.bond_5y       - LAG(r.bond_5y)       OVER w AS d_bond
    FROM monthly AS m
    JOIN rates_long AS r USING (month)
    WINDOW w AS (ORDER BY m.month)
)
SELECT
    lag_months,
    ROUND(CORR(a.d_mortgage, b.d_repo)::numeric, 2)   AS repo,
    ROUND(CORR(a.d_mortgage, b.d_pribor)::numeric, 2) AS pribor_1y,
    ROUND(CORR(a.d_mortgage, b.d_bond)::numeric, 2)   AS bond_5y
FROM generate_series(0, 6) AS lag_months
JOIN changes AS a ON TRUE
JOIN changes AS b ON b.month = a.month - lag_months * INTERVAL '1 month'
GROUP BY lag_months
ORDER BY lag_months;

-- 3. Spread between mortgage rate and CNB rate by year
SELECT
    EXTRACT(YEAR FROM month)::int            AS year,
    ROUND(AVG(repo_rate), 2)                 AS repo_rate,
    ROUND(AVG(mortgage_rate), 2)             AS mortgage_rate,
    ROUND(AVG(mortgage_rate - repo_rate), 2) AS spread
FROM monthly
GROUP BY 1
ORDER BY 1;

