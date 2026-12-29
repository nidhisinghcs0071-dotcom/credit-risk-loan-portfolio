-- Q9. Collection efficiency by zone, every month (for the trend chart).
-- CE = collected / demand. Demand = this month's EMI + anything already overdue. Prepayments are excluded.
SELECT
    s.snapshot_month,
    z.zone,
    SUM(s.demand)                                      AS demand,
    SUM(s.collected)                                   AS collected,
    ROUND(100.0 * SUM(s.collected) / SUM(s.demand), 2) AS ce_pct
FROM monthly_snapshots s
JOIN loans l          ON l.loan_id = s.loan_id
JOIN borrowers b      ON b.borrower_id = l.borrower_id
JOIN pincode_lookup p ON p.pincode = b.pincode
JOIN state_zone z     ON z.state = p.state
GROUP BY s.snapshot_month, z.zone
ORDER BY s.snapshot_month, z.zone;
