-- =====================================================================
-- Aufgabe 2-2: CREATE TABLE Statements zum Aufsetzen der DB
-- =====================================================================

-- 1. Filiale (FK auf Mitarbeiter.PersonalNr wird unten via ALTER TABLE gesetzt)
CREATE TABLE Filiale (
    FilialNr          INTEGER       NOT NULL,
    Bezeichnung       VARCHAR(100)  NOT NULL,
    Strasse           VARCHAR(120)  NOT NULL,
    Ort               VARCHAR(80)   NOT NULL,
    LeiterPersonalNr  INTEGER       NULL,
    CONSTRAINT PK_Filiale PRIMARY KEY (FilialNr),
    CONSTRAINT UQ_Filiale_Leiter UNIQUE (LeiterPersonalNr)
);

-- 2. Mitarbeiter
CREATE TABLE Mitarbeiter (
    PersonalNr            INTEGER         NOT NULL,
    Vorname               VARCHAR(60)     NOT NULL,
    Nachname              VARCHAR(60)     NOT NULL,
    Gehalt                DECIMAL(10, 2)  DEFAULT 0 NOT NULL,
    FilialNr              INTEGER         NOT NULL,
    VorgesetzterPersonalNr INTEGER        NULL,
    CONSTRAINT PK_Mitarbeiter PRIMARY KEY (PersonalNr),
    CONSTRAINT FK_Mitarbeiter_Filiale FOREIGN KEY (FilialNr)
        REFERENCES Filiale (FilialNr),
    CONSTRAINT FK_Mitarbeiter_Vorgesetzter FOREIGN KEY (VorgesetzterPersonalNr)
        REFERENCES Mitarbeiter (PersonalNr),
    CONSTRAINT CHK_Mitarbeiter_Gehalt CHECK (Gehalt >= 0)
);

-- Circular Foreign Key Filiale.LeiterPersonalNr -> Mitarbeiter.PersonalNr nachträglich anlegen
ALTER TABLE Filiale
    ADD CONSTRAINT FK_Filiale_Leiter FOREIGN KEY (LeiterPersonalNr)
        REFERENCES Mitarbeiter (PersonalNr)
        ON DELETE SET NULL;

-- 3. Fahrzeug
CREATE TABLE Fahrzeug (
    FahrgestellNr  VARCHAR(30)  NOT NULL,
    Kennzeichen    VARCHAR(20)  NOT NULL,
    Marke          VARCHAR(60)  NOT NULL,
    Modell         VARCHAR(60)  NOT NULL,
    Baujahr        INTEGER      NOT NULL,
    FilialNr       INTEGER      NOT NULL,
    CONSTRAINT PK_Fahrzeug PRIMARY KEY (FahrgestellNr),
    CONSTRAINT UQ_Fahrzeug_Kennzeichen UNIQUE (Kennzeichen),
    CONSTRAINT FK_Fahrzeug_Filiale FOREIGN KEY (FilialNr)
        REFERENCES Filiale (FilialNr),
    CONSTRAINT CHK_Fahrzeug_Baujahr CHECK (Baujahr >= 1900)
);

-- 4. Subtypen
CREATE TABLE PKW (
    FahrgestellNr  VARCHAR(30)  NOT NULL,
    Sitzplaetze    INTEGER      NOT NULL,
    Tueranzahl     INTEGER      NOT NULL,
    CONSTRAINT PK_PKW PRIMARY KEY (FahrgestellNr),
    CONSTRAINT FK_PKW_Fahrzeug FOREIGN KEY (FahrgestellNr)
        REFERENCES Fahrzeug (FahrgestellNr)
        ON DELETE CASCADE,
    CONSTRAINT CHK_PKW_Sitzplaetze CHECK (Sitzplaetze > 0),
    CONSTRAINT CHK_PKW_Tueranzahl CHECK (Tueranzahl > 0)
);

CREATE TABLE Transporter (
    FahrgestellNr  VARCHAR(30)     NOT NULL,
    Nutzlast       DECIMAL(10, 2)  NOT NULL,
    Ladevolumen    DECIMAL(10, 2)  NOT NULL,
    CONSTRAINT PK_Transporter PRIMARY KEY (FahrgestellNr),
    CONSTRAINT FK_Transporter_Fahrzeug FOREIGN KEY (FahrgestellNr)
        REFERENCES Fahrzeug (FahrgestellNr)
        ON DELETE CASCADE,
    CONSTRAINT CHK_Transporter_Nutzlast CHECK (Nutzlast >= 0),
    CONSTRAINT CHK_Transporter_Ladevolumen CHECK (Ladevolumen >= 0)
);

-- 5. Kunde & mehrwertiges Attribut Telefonnummer
CREATE TABLE Kunde (
    KundenNr        INTEGER      NOT NULL,
    Name            VARCHAR(120) NOT NULL,
    Geburtsdatum    DATE         NOT NULL,
    FuehrerscheinNr VARCHAR(40)  NOT NULL,
    CONSTRAINT PK_Kunde PRIMARY KEY (KundenNr),
    CONSTRAINT UQ_Kunde_Fuehrerschein UNIQUE (FuehrerscheinNr)
);

CREATE TABLE Kunde_Telefonnummer (
    KundenNr        INTEGER       NOT NULL,
    Telefonnummer   VARCHAR(30)   NOT NULL,
    Laendervorwahl  VARCHAR(8)    NOT NULL,
    Typ             VARCHAR(20)   NOT NULL,
    IstHauptnummer  CHAR(1)       NOT NULL,
    IstVerifiziert  CHAR(1)       NOT NULL,
    ErstelltAm      DATE          NOT NULL,
    Notiz           VARCHAR(200),
    CONSTRAINT PK_Kunde_Telefonnummer PRIMARY KEY (KundenNr, Telefonnummer),
    CONSTRAINT FK_Kunde_Tel_Kunde FOREIGN KEY (KundenNr)
        REFERENCES Kunde (KundenNr)
        ON DELETE NO ACTION,
    CONSTRAINT CHK_Kunde_Tel_Typ
        CHECK (Typ IN ('MOBIL', 'PRIVAT', 'GESCHAEFTLICH')),
    CONSTRAINT CHK_Kunde_Tel_Haupt
        CHECK (IstHauptnummer IN ('J', 'N')),
    CONSTRAINT CHK_Kunde_Tel_Verifiziert
        CHECK (IstVerifiziert IN ('J', 'N'))
);

-- 6. Schwache Entitaet Schaden (zusammengesetzter PK aus FahrgestellNr + SchadenNr)
CREATE TABLE Schaden (
    FahrgestellNr  VARCHAR(30)     NOT NULL,
    SchadenNr      INTEGER         NOT NULL,
    Datum          DATE            NOT NULL,
    Beschreibung   VARCHAR(500)    NOT NULL,
    Kosten         DECIMAL(10, 2)  NOT NULL,
    CONSTRAINT PK_Schaden PRIMARY KEY (FahrgestellNr, SchadenNr),
    CONSTRAINT FK_Schaden_Fahrzeug FOREIGN KEY (FahrgestellNr)
        REFERENCES Fahrzeug (FahrgestellNr)
        ON DELETE NO ACTION,
    CONSTRAINT CHK_Schaden_Kosten CHECK (Kosten >= 0)
);

-- 7. Beziehung wartet (Mitarbeiter wartet Fahrzeug am Datum)
CREATE TABLE Wartung (
    PersonalNr     INTEGER      NOT NULL,
    FahrgestellNr  VARCHAR(30)  NOT NULL,
    Datum          DATE         NOT NULL,
    CONSTRAINT PK_Wartung PRIMARY KEY (PersonalNr, FahrgestellNr, Datum),
    CONSTRAINT FK_Wartung_Mitarbeiter FOREIGN KEY (PersonalNr)
        REFERENCES Mitarbeiter (PersonalNr),
    CONSTRAINT FK_Wartung_Fahrzeug FOREIGN KEY (FahrgestellNr)
        REFERENCES Fahrzeug (FahrgestellNr)
        ON DELETE NO ACTION
);

-- 8. Ternaere Beziehung mietet mit Surrogatschluessel MieteID
CREATE TABLE Miete (
    MieteID        INTEGER         NOT NULL,
    KundenNr       INTEGER         NOT NULL,
    FahrgestellNr  VARCHAR(30)     NOT NULL,
    PersonalNr     INTEGER         NOT NULL,
    Mietbeginn     DATE            NOT NULL,
    Mietende       DATE            NULL,
    Preis          DECIMAL(10, 2)  NOT NULL,
    CONSTRAINT PK_Miete PRIMARY KEY (MieteID),
    CONSTRAINT FK_Miete_Kunde FOREIGN KEY (KundenNr)
        REFERENCES Kunde (KundenNr),
    CONSTRAINT FK_Miete_Fahrzeug FOREIGN KEY (FahrgestellNr)
        REFERENCES Fahrzeug (FahrgestellNr),
    CONSTRAINT FK_Miete_Mitarbeiter FOREIGN KEY (PersonalNr)
        REFERENCES Mitarbeiter (PersonalNr)
        ON DELETE SET NULL,
    CONSTRAINT CHK_Miete_Preis CHECK (Preis >= 0),
    CONSTRAINT CHK_Miete_Zeitraum CHECK (Mietende IS NULL OR Mietende >= Mietbeginn)
);
