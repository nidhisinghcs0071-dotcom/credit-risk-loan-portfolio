-- Q7. Which borrowers are risky? Credit score band x sourcing channel.
-- Bad rate = % of loans ever more than 90 days late within 12 months on book. Only segments with 100+ loans.
WITH first_bad AS (
    SELECT loan_id, MIN(CASE WHEN dpd > 90 THEN mob END) AS first_mob_90plus,
           MAX(CASE WHEN status = 'Written-off' THEN 1 ELSE 0 END) AS written_off
    FROM monthly_snapshots
    GROUP BY loan_id
)
SELECT
    b.credit_score_band,
    l.sourcing_channel,
    COUNT(*)                                                                          AS loans,
    ROUND(AVG(l.loan_amount) / 1e5, 2)                                                AS avg_ticket_lakh,
    ROUND(100.0 * SUM(CASE WHEN f.first_mob_90plus <= 12 THEN 1 ELSE 0 END) / COUNT(*), 2) AS bad_rate_mob12_pct,
    ROUND(100.0 * SUM(f.written_off) / COUNT(*), 2)                                   AS written_off_pct
FROM loans l
JOIN borrowers b ON b.borrower_id = l.borrower_id
JOIN first_bad f ON f.loan_id = l.loan_id
GROUP BY b.credit_score_band, l.sourcing_channel
HAVING COUNT(*) >= 100
ORDER BY bad_rate_mob12_pct DESC;
