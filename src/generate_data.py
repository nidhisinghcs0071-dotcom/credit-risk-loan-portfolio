"""
Generate a synthetic loan portfolio for a mid-size Indian NBFC.

Output (data/raw/):
  borrowers.csv          one row per borrower (who they are, where they live)
  loans.csv              one row per loan (what was given, when, through which channel)
  monthly_snapshots.csv  one row per loan per month (what was due, what was paid, DPD)

The data is SYNTHETIC. Risk patterns are planted on purpose so the analysis
has something real to find. They are listed in README.md under "Planted patterns".

Run:  python src/generate_data.py
"""
# importing libraries
from pathlib import Path
import numpy as np
import pandas as pd

# setting fixed values (same seed = same data every run)
SEED = 42
N_LOANS = 10_000
FIRST_DISB = pd.Timestamp("2023-04-01")   # FY24 start
LAST_DISB = pd.Timestamp("2025-03-01")    # FY25 end
LAST_SNAPSHOT = pd.Timestamp("2026-03-01")  # every vintage has >= 12 months on book
WRITE_OFF_AT = 7                          # 7 missed EMIs = 180+ DPD -> written off

# setting the output folder
OUT = Path(__file__).resolve().parents[1] / "data" / "raw"
# creating the random number generator
rng = np.random.default_rng(SEED)

# ---------------------------------------------------------------- reference data
# Real pincodes. Their state comes later from the India Post API (notebook 01).
PINCODES = {
    # pincode: weight (share of borrowers)
    110001: 5, 110092: 4, 122001: 4, 201301: 4, 226001: 4, 141001: 3, 302001: 3,   # North
    400001: 5, 411001: 4, 440001: 3, 380001: 4, 395001: 3,                         # West
    560001: 5, 600001: 4, 641001: 3, 500001: 4, 682001: 3, 530001: 3,              # South
    700001: 4, 800001: 4, 751001: 3, 834001: 3,                                    # East
    452001: 3, 462001: 3, 492001: 3,                                               # Central
    781001: 3, 793001: 2,                                                          # North-East
}
EAST = {700001, 800001, 751001, 834001}
SOUTH = {560001, 600001, 641001, 500001, 682001, 530001}

PRODUCTS = {
    # name: (share, min amount, max amount, tenures, rate range %, risk factor)
    "Personal Loan":  (0.45, 50_000, 500_000, [12, 24, 36], (16, 24), 1.2),
    "Two-Wheeler":    (0.35, 60_000, 150_000, [12, 24, 36], (12, 16), 1.0),
    "MSME Business":  (0.20, 200_000, 1_500_000, [24, 36, 48], (18, 22), 0.9),
}
SCORE_BANDS = {"750+": (0.30, 0.55), "700-749": (0.35, 1.0), "650-699": (0.25, 1.8), "<650": (0.10, 3.0)}
CHANNELS = {"Direct": (0.40, 0.8), "DSA": (0.35, 1.4), "Digital Partner": (0.25, 1.1)}
INCOME_BANDS = ["<25K", "25K-50K", "50K-1L", "1L+"]


# creating a function to pick random values by their share
def pick(options: dict, n: int, shares=None):
    names = list(options)
    p = np.array([options[k][0] for k in names]) if shares is None else np.array(shares)
    return rng.choice(names, size=n, p=p / p.sum())


# ---------------------------------------------------------------- borrowers + loans
# making the list of disbursal months
months = pd.date_range(FIRST_DISB, LAST_DISB, freq="MS")
# more loans in later months (book growing) and a festive spike in Oct-Dec 2023
w = np.linspace(1.0, 1.6, len(months))
festive = months.isin(pd.to_datetime(["2023-10-01", "2023-11-01", "2023-12-01"]))
w[festive] *= 1.8
# picking a disbursal month for each loan
disb_month = rng.choice(months, size=N_LOANS, p=w / w.sum())
disb_month = pd.to_datetime(disb_month)
# marking loans given in Oct-Dec 2023
is_festive = disb_month.isin(pd.to_datetime(["2023-10-01", "2023-11-01", "2023-12-01"]))

# picking product for each loan
product = pick(PRODUCTS, N_LOANS)
# picking credit score band for each borrower
score_band = pick(SCORE_BANDS, N_LOANS)
# festive push: sales leaned on DSAs, so channel mix shifts in those months
channel = np.where(
    is_festive,
    pick(CHANNELS, N_LOANS, shares=[0.25, 0.55, 0.20]),
    pick(CHANNELS, N_LOANS),
)
# picking pincode for each borrower
pincode = rng.choice(list(PINCODES), size=N_LOANS, p=np.array(list(PINCODES.values())) / sum(PINCODES.values()))
# picking income band
income_band = rng.choice(INCOME_BANDS, size=N_LOANS, p=[0.20, 0.40, 0.28, 0.12])
# picking employment type (MSME borrowers are always self-employed)
employment = rng.choice(["Salaried", "Self-employed"], size=N_LOANS, p=[0.62, 0.38])
employment = np.where(product == "MSME Business", "Self-employed", employment)
# picking age
age = rng.integers(22, 61, size=N_LOANS)

# creating empty arrays for amount, tenure and rate
amount, tenure, rate = np.zeros(N_LOANS), np.zeros(N_LOANS, int), np.zeros(N_LOANS)
# filling amount, tenure and rate product by product
for name, (_, lo, hi, tenures, (r_lo, r_hi), _) in PRODUCTS.items():
    m = product == name
    k = m.sum()
    amount[m] = np.round(rng.uniform(lo, hi, k) / 5_000) * 5_000
    tenure[m] = rng.choice(tenures, size=k)
    rate[m] = np.round(rng.uniform(r_lo, r_hi, k), 1)

# calculating monthly interest rate
r = rate / 100 / 12
# calculating EMI with the standard EMI formula
emi = np.round(amount * r * (1 + r) ** tenure / ((1 + r) ** tenure - 1))

# making the borrowers table
borrowers = pd.DataFrame({
    "borrower_id": [f"B{i:05d}" for i in range(1, N_LOANS + 1)],
    "age": age,
    "employment_type": employment,
    "monthly_income_band": income_band,
    "credit_score_band": score_band,
    "pincode": pincode,
})
# making the loans table
loans = pd.DataFrame({
    "loan_id": [f"L{i:05d}" for i in range(1, N_LOANS + 1)],
    "borrower_id": borrowers["borrower_id"],
    "product": product,
    "sourcing_channel": channel,
    "disbursal_month": disb_month.strftime("%Y-%m-%d"),
    "disbursal_quarter": [f"{d.year}-Q{(d.month - 1) // 3 + 1}" for d in disb_month],
    "loan_amount": amount.astype(int),
    "tenure_months": tenure,
    "interest_rate_pct": rate,
    "emi": emi.astype(int),
})
# sorting loans by disbursal month
loans = loans.sort_values(["disbursal_month", "loan_id"]).reset_index(drop=True)
# putting borrowers in the same order as loans
borrowers = borrowers.set_index("borrower_id").loc[loans["borrower_id"]].reset_index()

# ---------------------------------------------------------------- risk per loan
# calculating a risk number for each loan (higher = more likely to miss EMIs)
risk = (
    np.array([PRODUCTS[p][5] for p in product])
    * np.array([SCORE_BANDS[s][1] for s in score_band])
    * np.array([CHANNELS[c][1] for c in channel])
    * np.where(is_festive, 1.7, 1.0)                        # planted: festive vintage is worse
    * np.where(np.isin(income_band, ["<25K"]), 1.3, 1.0)
)
# collection strength of the zone: changes how often late borrowers come back
# setting how often late borrowers pay back, by zone (East lower, South higher)
cure_factor = np.where(np.isin(pincode, list(EAST)), 0.60, np.where(np.isin(pincode, list(SOUTH)), 1.15, 1.0))
# picking an EMI due day for each loan (used to calculate DPD)
due_day = rng.integers(1, 31, size=N_LOANS)  # used to turn "missed EMIs" into DPD
# saving risk, cure factor and due day for each loan
risk_by_loan = dict(zip([f"L{i:05d}" for i in range(1, N_LOANS + 1)], zip(risk, cure_factor, due_day)))

# chance of paying nothing, by months late
ROLL = {1: 0.28, 2: 0.42, 3: 0.55, 4: 0.70, 5: 0.75, 6: 0.80}   # pay nothing -> one more EMI missed
# chance of paying everything overdue, by months late
CURE = {1: 0.45, 2: 0.25, 3: 0.12, 4: 0.06, 5: 0.04, 6: 0.03}   # pay everything overdue -> back to current
# chance of paying the whole loan early in a month
PREPAY = 0.006


# creating a function to turn DPD into a bucket name
def bucket(dpd: int, status: str) -> str:
    if status == "Written-off":
        return "Written-off"
    if dpd == 0:
        return "Current"
    if dpd <= 30:
        return "1-30"
    if dpd <= 60:
        return "31-60"
    if dpd <= 90:
        return "61-90"
    return "91-180"


# creating an empty list to save monthly rows
rows = []
# numbering every month: Apr 2023 = 1 ... Mar 2026 = 36
all_months = pd.date_range(FIRST_DISB, LAST_SNAPSHOT, freq="MS")
month_seq = {m: i + 1 for i, m in enumerate(all_months)}

# looping through each loan
for loan in loans.itertuples(index=False):
    # getting this loan's risk, cure factor and due day
    rk, cf, dday = risk_by_loan[loan.loan_id]
    # calculating monthly interest rate
    rm = loan.interest_rate_pct / 100 / 12
    # getting the disbursal month
    start = pd.Timestamp(loan.disbursal_month)
    unpaid = 0          # EMIs overdue right now
    months_late = 0     # how many months the oldest unpaid EMI is late (drives DPD)
    paid = 0            # EMIs paid so far
    mob = 0
    # looping month by month
    while True:
        mob += 1
        # getting this month's date
        snap = start + pd.DateOffset(months=mob)
        # stopping after the last month
        if snap > LAST_SNAPSHOT:
            break
        # calculating overdue amount at the start of the month
        overdue_open = unpaid * loan.emi
        emi_due = loan.emi if mob <= loan.tenure_months else 0   # no new EMI after maturity
        # adding this month's EMI to unpaid
        unpaid += 1 if emi_due else 0
        # calculating demand (everything to be paid now)
        demand = unpaid * loan.emi
        # picking a random number to decide what the borrower does
        u = rng.random()
        # deciding: pay nothing ("none"), pay one EMI ("one") or pay everything ("all")
        if months_late == 0:
            p_miss = min(0.013 * rk, 0.35)
            action = "none" if u < p_miss else "one"
        else:
            k = min(months_late, 6)
            p_roll = min(ROLL[k] * rk ** 0.35, 0.95)
            p_cure = CURE[k] * cf
            action = "none" if u < p_roll else ("all" if u < p_roll + p_cure else "one")
        # updating amounts based on what the borrower did
        if action == "none":
            collected = 0
            months_late += 1
        elif action == "one":
            collected = loan.emi
            unpaid -= 1
        else:
            collected = demand
            unpaid = 0
        # resetting months late if nothing is unpaid
        if unpaid == 0:
            months_late = 0
        # counting EMIs paid
        paid += collected // loan.emi
        # calculating principal outstanding after the EMIs paid
        bal = loan.loan_amount * (1 + rm) ** paid - loan.emi * ((1 + rm) ** paid - 1) / rm
        bal = max(round(bal), 0)
        # setting the loan status for this month
        status, prepaid = "Active", 0
        if months_late >= WRITE_OFF_AT:
            status = "Written-off"
        elif paid >= loan.tenure_months and unpaid == 0:
            status = "Closed"
        elif unpaid == 0 and rng.random() < PREPAY:
            status, prepaid, bal = "Closed", bal, 0   # paid the rest early (kept apart from EMI collection)
        # calculating DPD
        dpd = 0 if months_late == 0 else 30 * (months_late - 1) + int(dday)
        # saving this month's row into the list
        rows.append((
            loan.loan_id, snap.strftime("%Y-%m-%d"), month_seq[snap], mob,
            int(overdue_open), int(emi_due), int(demand), int(collected), int(prepaid),
            unpaid, dpd, bucket(dpd, status), bal if status != "Closed" else 0, status,
        ))
        # stopping this loan once it is closed or written off
        if status != "Active":
            break

# converting the list into a dataframe
snapshots = pd.DataFrame(rows, columns=[
    "loan_id", "snapshot_month", "month_seq", "mob",
    "overdue_opening", "emi_due", "demand", "collected", "prepaid_amount",
    "missed_emis", "dpd", "dpd_bucket", "principal_outstanding", "status",
])

# creating the output folder and saving the 3 tables as csv files
OUT.mkdir(parents=True, exist_ok=True)
borrowers.to_csv(OUT / "borrowers.csv", index=False)
loans.to_csv(OUT / "loans.csv", index=False)
snapshots.to_csv(OUT / "monthly_snapshots.csv", index=False)
print(f"borrowers {len(borrowers):,} | loans {len(loans):,} | snapshots {len(snapshots):,}")
