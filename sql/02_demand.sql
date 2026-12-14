-- Volume year by year
WITH yearly AS (
    SELECT
        EXTRACT(YEAR FROM month)::int AS year,      --------------?
        COUNT(*)                      AS months,
        SUM(volume_mln) / 1000        AS volume_bln
    FROM monthly                                           -------?
    GROUP BY 1
)
SELECT
    year,
    months,
    ROUND(volume_bln, 1) AS volume_bln,
    CASE WHEN months = 12 THEN
        ROUND(100 * (volume_bln / LAG(volume_bln) OVER (ORDER BY year) - 1), 1)
    END AS yoy_pct
FROM yearly
ORDER BY year;

-- peak and bottom
WITH peak AS (
    SELECT month, volume_mln
    FROM monthly
    WHERE month BETWEEN '2020-01-01' AND '2022-12-01'
    ORDER BY volume_mln DESC
    LIMIT 1
),
bottom AS (
    SELECT month, volume_mln
    FROM monthly
    WHERE month > (SELECT month FROM peak) --------?
    ORDER BY volume_mln
    LIMIT 1
)
SELECT
    peak.month                             AS peak_month,
    ROUND(peak.volume_mln / 1000, 1)       AS peak_bln,
    bottom.month                           AS bottom_month,
    ROUND(bottom.volume_mln / 1000, 1)     AS bottom_bln,
    ROUND(100 * (bottom.volume_mln / peak.volume_mln - 1), 1) AS change_pct
FROM peak
CROSS JOIN bottom;

-- Demand changes
WITH yoy AS (
    SELECT
        month,
        100 * (volume_mln / LAG(volume_mln, 12) OVER (ORDER BY month) - 1) AS yoy_pct
    FROM monthly
)
SELECT month, ROUND(yoy_pct, 1) AS yoy_pct
FROM yoy
WHERE month BETWEEN '2022-01-01' AND '2023-12-01'
ORDER BY month;

-- 12 month peak
WITH rolling AS (                               ---------------?
    SELECT
        month,
        SUM(volume_mln) OVER (
            ORDER BY month
            ROWS BETWEEN 11 PRECEDING AND CURRENT ROW
        ) / 1000 AS volume_12m_bln,
        ROW_NUMBER() OVER (ORDER BY month) AS row_num
    FROM monthly
),
old_peak AS (                                ---------------?
    SELECT month, volume_12m_bln
    FROM rolling
    WHERE row_num >= 12 AND month <= '2022-12-01'
    ORDER BY volume_12m_bln DESC
    LIMIT 1
)
SELECT
    old_peak.month                    AS old_peak_month,
    ROUND(old_peak.volume_12m_bln, 1) AS old_peak_bln,
    rolling.month                     AS recovery_month,
    ROUND(rolling.volume_12m_bln, 1)  AS recovery_bln
FROM rolling
CROSS JOIN old_peak
WHERE rolling.month > old_peak.month          ----------------?
  AND rolling.volume_12m_bln > old_peak.volume_12m_bln
ORDER BY rolling.month
LIMIT 1;


