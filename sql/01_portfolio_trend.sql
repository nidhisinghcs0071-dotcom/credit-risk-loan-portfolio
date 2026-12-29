-- Q1. How is the book moving month by month? (portfolio risk monitoring)
-- POS = principal outstanding of active loans. 30+ / 90+ = share of POS that is more than 30 / 90 days late.
-- 90+ POS % is the NPA-style number a lender reports.
SELECT
    snapshot_month,
    SUM(CASE WHEN status = 'Active' THEN 1 ELSE 0 END)                                   AS active_loans,
    ROUND(SUM(CASE WHEN status = 'Active' THEN principal_outstanding ELSE 0 END) / 1e7, 2) AS pos_cr,
    ROUND(100.0 * SUM(CASE WHEN status = 'Active' AND dpd > 30 THEN principal_outstanding ELSE 0 END)
          / SUM(CASE WHEN status = 'Active' THEN principal_outstanding ELSE 0 END), 2)    AS pos_30plus_pct,
    ROUND(100.0 * SUM(CASE WHEN status = 'Active' AND dpd > 90 THEN principal_outstanding ELSE 0 END)
          / SUM(CASE WHEN status = 'Active' THEN principal_outstanding ELSE 0 END), 2)    AS pos_90plus_pct,
    SUM(CASE WHEN status = 'Written-off' THEN 1 ELSE 0 END)                              AS written_off_loans,
    ROUND(SUM(CASE WHEN status = 'Written-off' THEN principal_outstanding ELSE 0 END) / 1e5, 1) AS written_off_lakh
FROM monthly_snapshots
GROUP BY snapshot_month
ORDER BY snapshot_month;
