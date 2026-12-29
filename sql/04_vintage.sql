-- Q4. Vintage analysis: are loans given in some quarters going bad faster?
-- For each disbursal quarter: % of loans that were EVER more than 30 / 90 days late
-- within their first 3, 6 and 12 months on book (every quarter has at least 12 months of history).
WITH first_bad AS (
    SELECT
        loan_id,
        MIN(CASE WHEN dpd > 30 THEN mob END) AS first_mob_30plus,
        MIN(CASE WHEN dpd > 90 THEN mob END) AS first_mob_90plus
    FROM monthly_snapshots
    GROUP BY loan_id
)
SELECT
    l.disbursal_quarter,
    COUNT(*)                                                                         AS loans,
    ROUND(SUM(l.loan_amount) / 1e7, 2)                                               AS disbursed_cr,
    ROUND(100.0 * SUM(CASE WHEN f.first_mob_30plus <= 3  THEN 1 ELSE 0 END) / COUNT(*), 2) AS ever_30plus_mob3_pct,
    ROUND(100.0 * SUM(CASE WHEN f.first_mob_30plus <= 6  THEN 1 ELSE 0 END) / COUNT(*), 2) AS ever_30plus_mob6_pct,
    ROUND(100.0 * SUM(CASE WHEN f.first_mob_30plus <= 12 THEN 1 ELSE 0 END) / COUNT(*), 2) AS ever_30plus_mob12_pct,
    ROUND(100.0 * SUM(CASE WHEN f.first_mob_90plus <= 12 THEN 1 ELSE 0 END) / COUNT(*), 2) AS ever_90plus_mob12_pct,
    ROUND(100.0 * SUM(CASE WHEN l.sourcing_channel = 'DSA' THEN 1 ELSE 0 END) / COUNT(*), 1) AS dsa_share_pct
FROM loans l
LEFT JOIN first_bad f ON f.loan_id = l.loan_id
GROUP BY l.disbursal_quarter
ORDER BY l.disbursal_quarter;
