"""Generate compact, fixed-seed synthetic datasets for the app demos.

These examples are illustrative only; they are not patient data or a claim of
CDISC conformance. Run from any directory with the project Python environment.
"""
import csv
import random
from pathlib import Path

RNG = random.Random(20261021)
ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
DATA.mkdir(exist_ok=True)


def write_csv(name, columns, rows):
    with (DATA / name).open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow(columns)
        writer.writerows(rows)


# One subject-level ADSL supports the baseline, survival and AE demonstrations.
adsl_columns = ["STUDYID", "USUBJID", "TRT01P", "TRT01A", "ITTFL", "SAFFL",
                "AGE", "SEX", "RACE", "BMIBL", "ECOG"]
adsl_rows = []
subjects = []
for i in range(240):
    arm = "Control" if i % 2 else "Treatment"
    row = ["DEMO-001", f"DEMO-{i + 1:03d}", arm, arm,
           "N" if i % 31 == 0 else "Y", "N" if i % 37 == 0 else "Y",
           RNG.randint(30, 82), RNG.choice(["F", "M"]),
           RNG.choice(["Asian", "White", "Black", "Other"]),
           "" if i % 17 == 0 else round(RNG.uniform(18, 34), 1),
           RNG.choice(["0", "1", "2"])]
    adsl_rows.append(row)
    subjects.append(dict(zip(adsl_columns, row)))
write_csv("demo_adsl.csv", adsl_columns, adsl_rows)


# Long ADTTE: one record per subject and endpoint, with only analysis variables.
tte_columns = ["STUDYID", "USUBJID", "TRT01P", "PARAMCD", "AVAL", "CNSR", "AVALU"]
tte_rows = []
for subject in subjects:
    arm = subject["TRT01P"]
    for endpoint in ("OS", "PFS"):
        baseline_hazard = 0.00085 if endpoint == "OS" else 0.0018
        hazard = baseline_hazard * (1.0 if arm == "Control" else 0.78)
        event_time = RNG.expovariate(hazard)
        censor_time = RNG.uniform(360, 1100)
        event = event_time <= censor_time
        time = max(1, round(min(event_time, censor_time)))
        tte_rows.append([subject["STUDYID"], subject["USUBJID"], arm,
                         endpoint, time, 0 if event else 1, "DAYS"])
write_csv("demo_adtte.csv", tte_columns, tte_rows)


# Compact ADAE: common terms and the fields used by the AE summary controls.
ae_columns = ["STUDYID", "USUBJID", "TRT01A", "AEDECOD", "AETOXGR",
              "AEREL", "TRTEMFL", "AESER", "AEACN", "AESDTH"]
terms = [("Anemia", 0.34), ("Nausea", 0.30), ("Neutrophil count decreased", 0.23),
         ("Fatigue", 0.27), ("Rash", 0.14)]
ae_rows = []
for subject in subjects:
    treatment = subject["TRT01A"] == "Treatment"
    for term, base_rate in terms:
        if RNG.random() >= min(0.9, base_rate * (1.15 if treatment else 0.8)):
            continue
        grade = RNG.choices([1, 2, 3, 4], weights=[48, 34, 15, 3])[0]
        related = "Y" if RNG.random() < 0.78 else "N"
        emergent = "Y" if RNG.random() < 0.92 else "N"
        serious = "Y" if grade >= 3 and RNG.random() < 0.12 else "N"
        action = RNG.choices(["DOSE NOT CHANGED", "DOSE REDUCED", "DOSE INTERRUPTED",
                              "DRUG WITHDRAWN"], weights=[74, 10, 12, 4])[0]
        death = "Y" if serious == "Y" and RNG.random() < 0.015 else "N"
        ae_rows.append([subject["STUDYID"], subject["USUBJID"], subject["TRT01A"],
                        term, grade, related, emergent, serious, action, death])
write_csv("demo_adae.csv", ae_columns, ae_rows)

print(f"Generated {len(adsl_rows)} ADSL subjects, {len(tte_rows)} ADTTE records, "
      f"and {len(ae_rows)} ADAE records under {DATA}")
