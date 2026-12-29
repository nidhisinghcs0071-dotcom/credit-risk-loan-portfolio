-- Q6. Which zone collects worst? Collection efficiency, cure rate and 90+ share by zone.
-- Collection efficiency (CE) = amount collected / amount demanded (this month's EMI + overdue). Prepayments are excluded.
-- Cure rate = % of loans in the 1-30 bucket that are back to Current the next month.
WITH loan_zone AS (
    SELECT l.loan_id, z.zone
    FROM loans l
    JOIN borrowers b      ON b.borrower_id = l.borrower_id
    JOIN pincode_lookup p ON p.pincode = b.pincode
    JOIN state_zone z     ON z.state = p.state
),
last_month AS (SELECT MAX(month_seq) AS m FROM monthly_snapshots),
ce AS (                                   -- last 6 months
    SELECT lz.zone, ROUND(100.0 * SUM(s.collected) / SUM(s.demand), 2) AS ce_6m_pct
    FROM monthly_snapshots s
    JOIN loan_zone lz ON lz.loan_id = s.loan_id
    WHERE s.month_seq > (SELECT m - 6 FROM last_month)
    GROUP BY lz.zone
),
cure AS (                                 -- last 12 months
    SELECT lz.zone,
           ROUND(100.0 * SUM(CASE WHEN nxt.dpd_bucket = 'Current' THEN 1 ELSE 0 END) / COUNT(*), 2) AS cure_rate_1_30_pct
    FROM monthly_snapshots cur
    JOIN monthly_snapshots nxt ON nxt.loan_id = cur.loan_id AND nxt.month_seq = cur.month_seq + 1
    JOIN loan_zone lz ON lz.loan_id = cur.loan_id
    WHERE cur.dpd_bucket = '1-30'
      AND cur.month_seq > (SELECT m - 12 FROM last_month)
    GROUP BY lz.zone
),
book AS (                                 -- latest month
    SELECT lz.zone,
           COUNT(*) AS active_loans,
           ROUND(SUM(s.principal_outstanding) / 1e7, 2) AS pos_cr,
           ROUND(100.0 * SUM(CASE WHEN s.dpd > 90 THEN s.principal_outstanding ELSE 0 END)
                 / SUM(s.principal_outstanding), 2) AS pos_90plus_pct
    FROM monthly_snapshots s
    JOIN loan_zone lz ON lz.loan_id = s.loan_id
    WHERE s.month_seq = (SELECT m FROM last_month) AND s.status = 'Active'
    GROUP BY lz.zone
)
SELECT b.zone, b.active_loans, b.pos_cr, b.pos_90plus_pct, ce.ce_6m_pct, cure.cure_rate_1_30_pct
FROM book b
JOIN ce   ON ce.zone = b.zone
JOIN cure ON cure.zone = b.zone
ORDER BY ce.ce_6m_pct;
