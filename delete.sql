-- =====================================================================
-- Aufgabe 2-2: DELETE-Skript
-- =====================================================================

-- 1. Zirkulaeren Foreign Key aufloesen
ALTER TABLE Filiale DROP CONSTRAINT FK_Filiale_Leiter;

-- 2. Abhaengige Tabellen / Beziehungstabellen loeschen
DROP TABLE Miete;
DROP TABLE Wartung;
DROP TABLE Schaden;
DROP TABLE Kunde_Telefonnummer;
DROP TABLE PKW;
DROP TABLE Transporter;

-- 3. Kerntabellen loeschen
DROP TABLE Fahrzeug;
DROP TABLE Kunde;
DROP TABLE Mitarbeiter;
DROP TABLE Filiale;
