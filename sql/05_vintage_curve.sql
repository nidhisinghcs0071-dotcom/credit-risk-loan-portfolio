-- Q5. Vintage curves for the chart: cumulative % of loans ever 30+ DPD at each month on book (1-12).
WITH first_bad AS (
    SELECT loan_id, MIN(CASE WHEN dpd > 30 THEN mob END) AS first_mob_30plus
    FROM monthly_snapshots
    GROUP BY loan_id
),
mob_list AS (
    SELECT DISTINCT mob FROM monthly_snapshots WHERE mob <= 12
)
SELECT
    l.disbursal_quarter,
    m.mob,
    ROUND(100.0 * SUM(CASE WHEN f.first_mob_30plus <= m.mob THEN 1 ELSE 0 END) / COUNT(*), 2) AS cum_ever_30plus_pct
FROM loans l
JOIN first_bad f ON f.loan_id = l.loan_id
CROSS JOIN mob_list m
GROUP BY l.disbursal_quarter, m.mob
ORDER BY l.disbursal_quarter, m.mob;
