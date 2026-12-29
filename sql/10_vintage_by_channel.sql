-- Q10. Was 2023-Q4 bad only because it had more DSA loans?
-- Compare the same channel inside and outside 2023-Q4. If 2023-Q4 is still worse within each channel,
-- the channel mix does not explain it: something about that quarter itself (festive push, looser checks) does.
WITH first_bad AS (
    SELECT loan_id, MIN(CASE WHEN dpd > 90 THEN mob END) AS first_mob_90plus
    FROM monthly_snapshots
    GROUP BY loan_id
)
SELECT
    CASE WHEN l.disbursal_quarter = '2023-Q4' THEN '2023-Q4' ELSE 'Other quarters' END AS vintage_group,
    l.sourcing_channel,
    COUNT(*) AS loans,
    ROUND(100.0 * SUM(CASE WHEN f.first_mob_90plus <= 12 THEN 1 ELSE 0 END) / COUNT(*), 2) AS bad_rate_mob12_pct
FROM loans l
JOIN first_bad f ON f.loan_id = l.loan_id
GROUP BY CASE WHEN l.disbursal_quarter = '2023-Q4' THEN '2023-Q4' ELSE 'Other quarters' END, l.sourcing_channel
ORDER BY l.sourcing_channel, vintage_group;
