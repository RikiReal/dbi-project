-- Seed: DBS-2026W

-- PK
INSERT INTO Mitarbeiter (PersonalNr, Vorname, Nachname, Gehalt, FilialNr, VorgesetzterPersonalNr)
VALUES (1, 'Test', 'Duplikat', 2500.00, 1, NULL);
--psql:examples.sql:5: ERROR:  duplicate key value violates unique constraint "pk_mitarbeiter"
--DETAIL:  Key (personalnr)=(1) already exists.

-- FK
INSERT INTO PKW (FahrgestellNr, Sitzplaetze, Tueranzahl)
VALUES ('VIN-999999', 5, 5);
--psql:examples.sql:11: ERROR:  insert or update on table "pkw" violates foreign key constraint "fk_pkw_fahrzeug"
--DETAIL:  Key (fahrgestellnr)=(VIN-999999) is not present in table "fahrzeug".

-- Composite PK: same SchadenNr is allowed for DIFFERENT vehicles.
SELECT FahrgestellNr, SchadenNr, Beschreibung FROM Schaden WHERE SchadenNr = 1 ORDER BY FahrgestellNr LIMIT 2;
-- fahrgestellnr | schadennr |          beschreibung
-----------------+-----------+--------------------------------
-- VIN-000003    |         1 | Kratzer an der Ladekante
-- VIN-000004    |         1 | Reifen durch Nagel beschädigt
--(2 rows)
INSERT INTO Schaden (FahrgestellNr, SchadenNr, Datum, Beschreibung, Kosten)
VALUES ('VIN-000003', 1, '2025-11-29', 'Duplikat', 1234.56);
--psql:examples.sql:24: ERROR:  duplicate key value violates unique constraint "pk_schaden"
--DETAIL:  Key (fahrgestellnr, schadennr)=(VIN-000003, 1) already exists.


-- ON DELETE CASCADE
BEGIN;
INSERT INTO Fahrzeug (FahrgestellNr, Kennzeichen, Marke, Modell, Baujahr, FilialNr) VALUES ('CASCADE-000001', 'W-99999', 'BMW', '320d Touring', 2022, 1);
INSERT INTO PKW (FahrgestellNr, Sitzplaetze, Tueranzahl) VALUES ('CASCADE-000001', 5, 5);
INSERT INTO Schaden (FahrgestellNr, SchadenNr, Datum, Beschreibung, Kosten) VALUES ('CASCADE-000001', 1, '2025-11-29', 'Testschaden', 100.00);
SELECT * FROM PKW WHERE FahrgestellNr = 'CASCADE-000001';
-- fahrgestellnr  | sitzplaetze | tueranzahl
------------------+-------------+------------
-- CASCADE-000001 |           5 |          5
--(1 row)
SELECT * FROM Schaden WHERE FahrgestellNr = 'CASCADE-000001';
 fahrgestellnr  | schadennr |   datum    | beschreibung | kosten
----------------+-----------+------------+--------------+--------
 CASCADE-000001 |         1 | 2025-11-29 | Testschaden  | 100.00
(1 row)
--CONSTRAINT FK_PKW_Fahrzeug FOREIGN KEY (FahrgestellNr) REFERENCES Fahrzeug (FahrgestellNr) ON DELETE CASCADE,
--CONSTRAINT FK_Schaden_Fahrzeug FOREIGN KEY (FahrgestellNr) REFERENCES Fahrzeug (FahrgestellNr) ON DELETE CASCADE,
DELETE FROM Fahrzeug WHERE FahrgestellNr = 'CASCADE-000001';
--DELETE 1
SELECT * FROM PKW WHERE FahrgestellNr = 'CASCADE-000001';
-- fahrgestellnr | sitzplaetze | tueranzahl
-----------------+-------------+------------
--(0 rows)
SELECT * FROM Schaden WHERE FahrgestellNr = 'CASCADE-000001';
-- fahrgestellnr | schadennr | datum | beschreibung | kosten
-----------------+-----------+-------+--------------+--------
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
SELECT m.KundenNr, m.FahrgestellNr, k.Name AS Kundenname, v.Kennzeichen, v.Marke,
       v.Modell, f.Bezeichnung AS Filiale, e.Vorname AS MitarbeiterVorname,
       e.Nachname AS MitarbeiterNachname, m.Mietbeginn, m.Mietende, m.Preis
FROM Miete m
JOIN Kunde k ON k.KundenNr = m.KundenNr
JOIN Fahrzeug v ON v.FahrgestellNr = m.FahrgestellNr
JOIN Filiale f ON f.FilialNr = v.FilialNr
LEFT JOIN Mitarbeiter e ON e.PersonalNr = m.PersonalNr;
--CREATE VIEW

-- Query the view: all open rentals.
SELECT KundenNr, FahrgestellNr, Kundenname, Kennzeichen, Marke, Modell, Filiale, Mietbeginn, Preis
FROM V_Mietuebersicht
WHERE Mietende IS NULL
ORDER BY Mietbeginn, KundenNr, FahrgestellNr;
-- kundennr | fahrgestellnr |      kundenname      | kennzeichen |     marke     |     modell     |     filiale      | mietbeginn |  preis
------------+---------------+----------------------+-------------+---------------+----------------+------------------+------------+---------
--       25 | VIN-000036    | Benedikta Schumacher | G-00036     | Volkswagen    | Polo           | Graz Zentrum     | 2026-09-11 |  840.00
--        2 | VIN-000026    | Dietmar Schreiber    | K-00026     | Škoda        | Kodiaq         | Klagenfurt Süd  | 2026-09-17 | 1232.00
--       53 | VIN-000001    | Maximilian Werner    | W-00001     | BMW           | 320d Touring   | Wien Mitte       | 2026-09-18 | 1430.00
--       17 | VIN-000010    | Heiko Brandt         | S-00010     | Mercedes-Benz | Sprinter       | Salzburg Zentrum | 2026-09-20 | 1595.00
--       21 | VIN-000040    | Marion Simon         | B-00040     | Toyota        | Yaris          | Bregenz Zentrum  | 2026-09-26 |  220.00
--       61 | VIN-000030    | Elfriede Müller     | I-00030     | Opel          | Movano         | Innsbruck West   | 2026-09-26 |  675.00
--        4 | VIN-000018    | Ottomar Werner       | W-00018     | Volkswagen    | Passat Variant | Wien Mitte       | 2026-09-27 |  300.00
--        7 | VIN-000024    | Swetlana Arnold      | I-00024     | Škoda        | Octavia Combi  | Innsbruck West   | 2026-09-30 |   65.00
--       71 | VIN-000051    | Marietta Kühn       | B-00051     | Toyota        | Yaris          | Bregenz Zentrum  | 2026-10-01 |   44.00
--(9 rows)
