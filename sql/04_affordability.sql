-- Share of the average gross wage spent on a mortgage payment
-- Assumptions: 60 m2 flat, 80% loan, 30 years (360 payments)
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
FROM payments
ORDER BY region, year;