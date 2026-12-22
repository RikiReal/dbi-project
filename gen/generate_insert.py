import json
import random
from collections import defaultdict
from datetime import date, timedelta
from decimal import Decimal
from pathlib import Path

TABLE_ORDER = (
    "Filiale", "Mitarbeiter", "Fahrzeug", "PKW", "Transporter", "Kunde",
    "Kunde_Telefonnummer", "Schaden", "Wartung", "Miete",
)
CENT = Decimal("0.01")
def load_json(path:str):
    with open(path,encoding="utf-8") as file:
        return json.load(file)


def money(rng, low, high):
    lo, hi = int(Decimal(str(low)) * 100), int(Decimal(str(high)) * 100)
    return (Decimal(rng.randint(lo, hi)) / 100).quantize(CENT)

def random_date(rng, date_from, date_to):
    return date_from + timedelta(days=rng.randint(0, (date_to - date_from).days))

def literal(value):
    if value is None:
        return "NULL"
    if isinstance(value, Decimal):
        return format(value, "f")
    if isinstance(value, (int, float)):
        return str(value)
    if isinstance(value, date):
        return "'" + value.isoformat() + "'"
    escaped = str(value).replace("'", "''")
    return "'" + escaped + "'"

def insert(table, row):
    columns = ", ".join(row)
    values = ", ".join(literal(value) for value in row.values())
    return f"INSERT INTO {table} ({columns}) VALUES ({values});"

def manager_update(branch, employee):
    return (
        f"UPDATE Filiale SET LeiterPersonalNr = {literal(employee)} "
        f"WHERE FilialNr = {literal(branch)};"
    )

def generate(seed:int|str):
    rng = random.Random(seed)
    names = load_json("names.json")
    branches = load_json("branches.json")
    models = load_json("vehicle_models.json")
    damage_templates = load_json("damage_templates.json")
    phone_types = load_json("phone_types.json")
    n_branches = 6
    n_employees = 36
    n_cars = 60
    n_customers = 80
    n_rentals = 160
    n_service = 100
    n_damage = 35
    operation_start = date(2023,1,1)
    operation_current = date(2026,10,1)

    rows = {table: [] for table in TABLE_ORDER}
    managers = {}
    employees_by_branch = defaultdict(list)

    def full_name():
        return rng.choice(names["vorname"]), rng.choice(names["nachname"])

    #filiale
    selected_branches = rng.sample(branches, n_branches)
    for branch_id, branch in enumerate(selected_branches, 1):
        rows["Filiale"].append({
            "FilialNr": branch_id,
            "Bezeichnung": branch["Bezeichnung"],
            "Strasse": branch["Strasse"],
            "Ort": branch["Ort"],
            "LeiterPersonalNr": None,
        })

    gehalt_min = 2300
    gehalt_max = 3800
    # filial leiter
    for employee_id, branch_id in enumerate(range(1, n_branches + 1), 1):
        first, last = full_name()
        managers[branch_id] = employee_id
        employees_by_branch[branch_id].append(employee_id)
        rows["Mitarbeiter"].append({
            "PersonalNr": employee_id,
            "Vorname": first, "Nachname": last,
            "Gehalt": money(rng, gehalt_min*1.5, gehalt_max*1.5),
            "FilialNr": branch_id,
            "VorgesetzterPersonalNr": None,
        })
    # filial mitrbeiter
    for employee_id in range(n_branches + 1, n_employees + 1):
        branch_id = rng.randint(1, n_branches)
        first, last = full_name()
        employees_by_branch[branch_id].append(employee_id)
        rows["Mitarbeiter"].append({
            "PersonalNr": employee_id,
            "Vorname": first, "Nachname": last,
            "Gehalt": money(rng,gehalt_min, gehalt_max),
            "FilialNr": branch_id,
            "VorgesetzterPersonalNr": managers[branch_id],
        })

    # fahrzeuge
    pkw_count = max(1, min(n_cars - 1, round(n_cars * 0.72)))
    types = ["PKW"] * pkw_count + ["Transporter"] * (n_cars - pkw_count)
    rng.shuffle(types)
    models_by_type = {kind: [m for m in models if m["typ"] == kind] for kind in ("PKW", "Transporter")}
    vehicle_meta = {}
    for number, kind in enumerate(types, 1):
        model = rng.choice(models_by_type[kind])
        year = rng.randint(model["baujahrMin"], min(model["baujahrMax"], operation_current.year))
        branch_id = ((number - 1) % n_branches) + 1 if number <= n_branches else rng.randint(1, n_branches)
        vin = "VIN-{laufnummer:06d}".format(laufnummer=number)
        plate = "{prefix}-{laufnummer:05d}".format(
            prefix=selected_branches[branch_id - 1]["kennzeichenPraefix"],
            laufnummer=number
        )
        rows["Fahrzeug"].append({
            "FahrgestellNr": vin,
            "Kennzeichen": plate,
            "Marke": model["Marke"],
            "Modell": model["Modell"],
            "Baujahr": year,
            "FilialNr": branch_id,
        })
        if kind == "PKW":
            rows["PKW"].append({
                "FahrgestellNr":vin,
                "Sitzplaetze":model["Sitzplaetze"],
                "Tueranzahl":model["Tueranzahl"]
            })
        else:
            rows["Transporter"].append({
                "FahrgestellNr": vin,
                "Nutzlast": model["Nutzlast"],
                "Ladevolumen": model["Ladevolumen"]
            })
        vehicle_meta[vin] = {
            "branch": branch_id,
            "earliest": date(year, 1, 1),
            "rate": Decimal(str(model["tagessatz"])),
        }

    #kunden
    for customer_id in range(1, n_customers + 1):
        first, last = full_name()
        birth = random_date(rng, date(1970,1,1), operation_start - timedelta(days=18*366))
        rows["Kunde"].append({
            "KundenNr": customer_id,
            "Name": f"{first} {last}",
            "Geburtsdatum": birth,
            "FuehrerscheinNr": "FS-{KundenNr:06d}".format(KundenNr=customer_id),
        })
        phone_count = rng.randint(1, 3)
        main = rng.randint(1, phone_count)
        for number in range(1, phone_count + 1):
            profile = rng.choices(phone_types, weights=[p["weight"] for p in phone_types], k=1)[0]
            is_main = number == main
            rows["Kunde_Telefonnummer"].append({
                "KundenNr": customer_id,
                "Telefonnummer": "000{KundenNr:06d}{laufnummer:02d}".format(KundenNr=customer_id,laufnummer=number),
                "Laendervorwahl": "+43", "Typ": profile["Typ"],
                "IstHauptnummer": "J" if is_main else "N",
                "IstVerifiziert": "J" if is_main or rng.random() < 0.85 else "N",
                "ErstelltAm": random_date(rng, operation_start, operation_current),
                "Notiz": rng.choice(profile["Notizen"]),
            })

    #miete
    occupied = defaultdict(list)
    vins = list(vehicle_meta)
    def overlaps(vin, start, end):
        return any(start <= previous_end and previous_start <= end for previous_start, previous_end in occupied[vin])
    for rental_id in range(1, n_rentals + 1):
        open_rental = rng.random() < 0.05
        duration = rng.randint(1, 30)
        for attempt in range(5000):
            vin = rng.choice(vins)
            meta = vehicle_meta[vin]
            start = random_date(rng, operation_start if not open_rental else operation_current - timedelta(days=duration), operation_current)
            end = None if open_rental else start + timedelta(days=duration)
            blocked_until = date.max if end is None else end
            if overlaps(vin, start, blocked_until):
                continue
            occupied[vin].append((start, blocked_until))
            rows["Miete"].append({
                "MieteID": rental_id,
                "KundenNr": rng.randint(1, n_customers),
                "FahrgestellNr": vin,
                "PersonalNr": rng.choice(employees_by_branch[meta["branch"]]),
                "Mietbeginn": start, "Mietende": end,
                # For open rentals this is a provisional estimate of the elapsed days.
                "Preis": (meta["rate"] * (max(1, (operation_current-start).days) if end is None else duration)).quantize(CENT),
            })
            break

    #schaden
    slots = [vin for vin in vins if vehicle_meta[vin]["earliest"] <= operation_current
             for _ in range(3)]
    damage_numbers = defaultdict(int)
    for vin in rng.sample(slots, n_damage):
        damage_numbers[vin] += 1
        template = rng.choice(damage_templates)
        rows["Schaden"].append({
            "FahrgestellNr": vin,
            "SchadenNr": damage_numbers[vin],
            "Datum": random_date(rng, max(operation_start,vehicle_meta[vin]["earliest"]), operation_current-timedelta(days=1)),
            "Beschreibung": template["Beschreibung"],
            "Kosten": money(rng, template["kostenMin"], template["kostenMax"]),
        })

    #wartungen
    service_keys = set()
    for _ in range(n_service):
        for attempt in range(5000):
            vin = rng.choice(vins)
            meta = vehicle_meta[vin]
            start = max(operation_start, meta["earliest"])
            if start > operation_current:
                continue
            day = random_date(rng, start, operation_current)
            employee = rng.choice(employees_by_branch[meta["branch"]])
            key = employee, vin, day
            if key in service_keys or overlaps(vin, day, day):
                continue
            service_keys.add(key)
            rows["Wartung"].append({
                "PersonalNr":employee,
                "FahrgestellNr":vin,
                "Datum":day
            })
            break

    return rows, managers

def emit_rows(rows, managers):
    sql = []
    employees = {row["PersonalNr"]: row for row in rows["Mitarbeiter"]}
    inserted = set()
    sql.append("-- Filiale + Leiter: INSERT Filiale, INSERT Leiter, UPDATE Filiale")
    for branch in rows["Filiale"]:
        branch = {**branch, "LeiterPersonalNr": None}
        branch_id = branch["FilialNr"]
        sql.append(insert("Filiale", branch))
        manager = managers.get(branch_id)
        if manager is not None:
            sql.append(insert("Mitarbeiter", employees[manager]))
            inserted.add(manager)
            sql.append(manager_update(branch_id, manager))
    sql.append("\n-- Übrige Mitarbeiter")
    for row in rows["Mitarbeiter"]:
        if row["PersonalNr"] not in inserted:
            sql.append(insert("Mitarbeiter", row))
    for table in TABLE_ORDER[2:]:
        sql.append(f"\n-- {table}")
        sql.extend(insert(table, row) for row in rows[table])
    return sql


def main():
    seed = "DBS-2026W"
    rows, managers = generate(seed)
    sql = [
        f"-- Seed: {seed}",
        ""
    ]
    sql.extend(emit_rows(rows, managers))
    result = "\n".join(sql) + "\n"
    Path("./insert.sql").write_text(result, encoding="utf-8")
    print(f"Wrote insert.sql (seed {seed})")

if __name__ == "__main__":
    main()
