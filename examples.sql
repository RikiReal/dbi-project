-- Seed: DBS-2026W

-- PK
INSERT INTO Mitarbeiter (PersonalNr, Vorname, Nachname, Gehalt, FilialNr, VorgesetzterPersonalNr)
VALUES (1, 'Test', 'Duplikat', 2500.00, 1, NULL);
--psql:gen/examples.sql:5: ERROR:  duplicate key value violates unique constraint "pk_mitarbeiter"
--DETAIL:  Key (personalnr)=(1) already exists.

-- FK
INSERT INTO PKW (FahrgestellNr, Sitzplaetze, Tueranzahl)
VALUES ('VIN-999999', 5, 5);
--psql:gen/examples.sql:11: ERROR:  insert or update on table "pkw" violates foreign key constraint "fk_pkw_fahrzeug"
--DETAIL:  Key (fahrgestellnr)=(VIN-999999) is not present in table "fahrzeug".

-- Composite PK: same SchadenNr is allowed for DIFFERENT vehicles.
SELECT FahrgestellNr, SchadenNr, Beschreibung FROM Schaden WHERE SchadenNr = 1 LIMIT 2;
--fahrgestellnr | schadennr |            beschreibung
-----------------+-----------+-------------------------------------
-- VIN-000053    |         1 | Lackschaden am Kotflügel
-- VIN-000025    |         1 | Kratzer an der hinteren Stoßstange
--(2 rows)

-- An exact repeat of the composite pair is rejected:
INSERT INTO Schaden (FahrgestellNr, SchadenNr, Datum, Beschreibung, Kosten)
VALUES ('VIN-000053', 1, '2025-11-29', 'Duplikat', 1234.56);
--psql:gen/examples.sql:25: ERROR:  duplicate key value violates unique constraint "pk_schaden"
--DETAIL:  Key (fahrgestellnr, schadennr)=(VIN-000053, 1) already exists.

-- ON DELETE CASCADE
BEGIN;
INSERT INTO Fahrzeug (FahrgestellNr, Kennzeichen, Marke, Modell, Baujahr, FilialNr) VALUES ('CASCADE-000001', 'W-99999', 'BMW', '320d Touring', 2022, 1);
INSERT INTO PKW (FahrgestellNr, Sitzplaetze, Tueranzahl) VALUES ('CASCADE-000001', 5, 5);
SELECT * FROM PKW WHERE FahrgestellNr = 'CASCADE-000001';
-- fahrgestellnr  | sitzplaetze | tueranzahl
------------------+-------------+------------
-- CASCADE-000001 |           5 |          5
--(1 row)
--CONSTRAINT FK_PKW_Fahrzeug FOREIGN KEY (FahrgestellNr) REFERENCES Fahrzeug (FahrgestellNr) ON DELETE CASCADE,
DELETE FROM Fahrzeug WHERE FahrgestellNr = 'CASCADE-000001';
--DELETE 1
SELECT * FROM PKW WHERE FahrgestellNr = 'CASCADE-000001';
-- fahrgestellnr | sitzplaetze | tueranzahl
-----------------+-------------+------------
--(0 rows)
ROLLBACK;

-- ON DELETE SET NULL
BEGIN;
INSERT INTO Filiale (FilialNr, Bezeichnung, Strasse, Ort, LeiterPersonalNr) VALUES (999, 'OnDelete Filial', 'SetNull Strasse', 'Wien', NULL);
INSERT INTO Mitarbeiter (PersonalNr, Vorname, Nachname, Gehalt, FilialNr, VorgesetzterPersonalNr) VALUES (999, 'On', 'Delete', 4469.98, 999, NULL);
UPDATE Filiale SET LeiterPersonalNr = 999 WHERE FilialNr = 999;
SELECT * FROM Filiale WHERE FilialNr = 999;
-- filialnr |   bezeichnung   |     strasse     | ort  | leiterpersonalnr
------------+-----------------+-----------------+------+------------------
--      999 | OnDelete Filial | SetNull Strasse | Wien |              999
--(1 row)
DELETE FROM Mitarbeiter WHERE PersonalNr = 999;
--DELETE 1
SELECT * FROM Filiale WHERE FilialNr = 999;  -- branch exists; LeiterPersonalNr NULL
-- filialnr |   bezeichnung   |     strasse     | ort  | leiterpersonalnr
------------+-----------------+-----------------+------+------------------
--      999 | OnDelete Filial | SetNull Strasse | Wien |
--(1 row)
ROLLBACK;

-- View: every rental with customer, car, employee and branch.
CREATE VIEW V_Mietuebersicht AS
SELECT m.MieteID, k.Name AS Kundenname, v.Kennzeichen, v.Marke,
       v.Modell, f.Bezeichnung AS Filiale, e.Vorname AS MitarbeiterVorname,
       e.Nachname AS MitarbeiterNachname, m.Mietbeginn, m.Mietende, m.Preis
FROM Miete m
JOIN Kunde k ON k.KundenNr = m.KundenNr
JOIN Fahrzeug v ON v.FahrgestellNr = m.FahrgestellNr
JOIN Filiale f ON f.FilialNr = v.FilialNr
LEFT JOIN Mitarbeiter e ON e.PersonalNr = m.PersonalNr;
--CREATE VIEW

-- Query the view: all open rentals.
SELECT MieteID, Kundenname, Kennzeichen, Marke, Modell, Filiale, Mietbeginn, Preis
FROM V_Mietuebersicht
WHERE Mietende IS NULL
ORDER BY Mietbeginn, MieteID;
-- mieteid |      kundenname       | kennzeichen |   marke    |    modell    |     filiale      | mietbeginn |  preis
-----------+-----------------------+-------------+------------+--------------+------------------+------------+---------
--      99 | Nicola Becker         | B-00051     | Toyota     | Yaris        | Bregenz Zentrum  | 2026-09-13 |  792.00
--     115 | Matthias Heinrich     | K-00023     | Volkswagen | Golf         | Klagenfurt Süd  | 2026-09-14 |  935.00
--     124 | Birk Schmitz          | B-00014     | BMW        | 320d Touring | Bregenz Zentrum  | 2026-09-19 | 1320.00
--     144 | Camilla Heinrich      | B-00027     | Kia        | Ceed         | Bregenz Zentrum  | 2026-09-21 |  490.00
--     128 | Vinzenz Franke        | B-00007     | Renault    | Clio         | Bregenz Zentrum  | 2026-09-24 |  294.00
--      35 | Edith Lang            | I-00030     | Opel       | Movano       | Innsbruck West   | 2026-09-26 |  675.00
--      89 | Philippa Voigt        | W-00029     | Volkswagen | Golf         | Wien Mitte       | 2026-09-26 |  275.00
--      52 | Hermenegild Schneider | W-00056     | Peugeot    | Expert       | Wien Mitte       | 2026-09-27 |  380.00
--     109 | Ulla Bergmann         | S-00016     | SEAT       | Ibiza        | Salzburg Zentrum | 2026-09-28 |  126.00
--     116 | Irmtraud Otto         | S-00003     | Kia        | Ceed         | Salzburg Zentrum | 2026-09-30 |   49.00
--     129 | Ivonne Köhler        | I-00034     | Volkswagen | Golf         | Innsbruck West   | 2026-10-01 |   55.00
--(11 rows)