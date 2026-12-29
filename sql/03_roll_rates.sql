-- Q3. Roll rates: of the loans in a bucket this month, where are they next month?
-- Last 12 months only. "Closed" and "Written-off" are kept as their own end states.
WITH pairs AS (
    SELECT
        cur.dpd_bucket AS from_bucket,
        CASE WHEN nxt.status IN ('Closed', 'Written-off') THEN nxt.status ELSE nxt.dpd_bucket END AS to_bucket
    FROM monthly_snapshots cur
    JOIN monthly_snapshots nxt
      ON nxt.loan_id = cur.loan_id
     AND nxt.month_seq = cur.month_seq + 1                        -- same loan, next month
    WHERE cur.status = 'Active'
      AND cur.month_seq > (SELECT MAX(month_seq) - 12 FROM monthly_snapshots)
)
SELECT
    from_bucket,
    to_bucket,
    COUNT(*) AS loans,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY from_bucket), 2) AS pct_of_from_bucket
FROM pairs
GROUP BY from_bucket, to_bucket
ORDER BY from_bucket, to_bucket;
