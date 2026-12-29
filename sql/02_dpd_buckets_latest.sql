-- Q2. Where does the book stand today? Active loans by DPD bucket in the latest month.
WITH latest AS (
    SELECT * FROM monthly_snapshots
    WHERE month_seq = (SELECT MAX(month_seq) FROM monthly_snapshots)
      AND status = 'Active'
)
SELECT
    dpd_bucket,
    COUNT(*)                                                    AS loans,
    ROUND(SUM(principal_outstanding) / 1e7, 2)                  AS pos_cr,
    ROUND(100.0 * SUM(principal_outstanding)
          / (SELECT SUM(principal_outstanding) FROM latest), 2) AS pos_share_pct
FROM latest
GROUP BY dpd_bucket
ORDER BY CASE dpd_bucket WHEN 'Current' THEN 0 WHEN '1-30' THEN 1 WHEN '31-60' THEN 2
                         WHEN '61-90' THEN 3 ELSE 4 END;
