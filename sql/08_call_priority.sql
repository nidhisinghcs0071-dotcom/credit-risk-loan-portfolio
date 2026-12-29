-- Q8. Who should collections call first this month?
-- Take every loan in the 1-30 bucket today. Give it the roll rate of its segment
-- (score band x channel: % of 1-30 loans that went to 31-60 next month, last 12 months).
-- Expected amount rolling = principal outstanding x segment roll rate. Call the biggest first.
WITH last_month AS (SELECT MAX(month_seq) AS m FROM monthly_snapshots),
seg_roll AS (
    SELECT b.credit_score_band, l.sourcing_channel,
           1.0 * SUM(CASE WHEN nxt.dpd_bucket = '31-60' THEN 1 ELSE 0 END) / COUNT(*) AS roll_rate
    FROM monthly_snapshots cur
    JOIN monthly_snapshots nxt ON nxt.loan_id = cur.loan_id AND nxt.month_seq = cur.month_seq + 1
    JOIN loans l     ON l.loan_id = cur.loan_id
    JOIN borrowers b ON b.borrower_id = l.borrower_id
    WHERE cur.dpd_bucket = '1-30'
      AND cur.month_seq > (SELECT m - 12 FROM last_month)
    GROUP BY b.credit_score_band, l.sourcing_channel
),
early_late AS (
    SELECT s.loan_id, s.dpd, s.principal_outstanding, l.product, l.sourcing_channel, b.credit_score_band, z.zone
    FROM monthly_snapshots s
    JOIN loans l          ON l.loan_id = s.loan_id
    JOIN borrowers b      ON b.borrower_id = l.borrower_id
    JOIN pincode_lookup p ON p.pincode = b.pincode
    JOIN state_zone z     ON z.state = p.state
    WHERE s.month_seq = (SELECT m FROM last_month)
      AND s.dpd_bucket = '1-30'
      AND s.status = 'Active'
)
SELECT
    RANK() OVER (ORDER BY e.principal_outstanding * r.roll_rate DESC) AS call_rank,
    e.loan_id, e.zone, e.product, e.credit_score_band, e.sourcing_channel, e.dpd,
    e.principal_outstanding,
    ROUND(100 * r.roll_rate, 1)                      AS segment_roll_rate_pct,
    ROUND(e.principal_outstanding * r.roll_rate)     AS expected_rolling_amount
FROM early_late e
JOIN seg_roll r
  ON r.credit_score_band = e.credit_score_band
 AND r.sourcing_channel = e.sourcing_channel
ORDER BY call_rank;
