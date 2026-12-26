-- =====================================================================
-- Example inserts for the triggers in trigger.sql
--
-- Each demo runs in one anonymous PL/SQL block and ends with ROLLBACK.
-- This is only for the examples: the demo rows are removed afterwards,
-- so the seed data stays unchanged and the script can be run again.
-- =====================================================================

SET SERVEROUTPUT ON;

-- ---------------------------------------------------------------------
-- Demo 1: Auto-increment
-- ---------------------------------------------------------------------
DECLARE
    v_kunden_nr Kunde.KundenNr%TYPE;
BEGIN
    DBMS_OUTPUT.PUT_LINE('--- Auto-Increment ---');

    -- KundenNr omitted: the trigger takes the next sequence value.
    INSERT INTO Kunde (Name, Geburtsdatum, FuehrerscheinNr)
    VALUES ('Testkunde A', DATE '1990-01-01', 'DEMO-FS-A')
    RETURNING KundenNr INTO v_kunden_nr;

    DBMS_OUTPUT.PUT_LINE('ohne KundenNr       -> KundenNr = ' || v_kunden_nr);

    -- KundenNr supplied: the trigger leaves it unchanged.
    INSERT INTO Kunde (KundenNr, Name, Geburtsdatum, FuehrerscheinNr)
    VALUES (500, 'Testkunde B', DATE '1990-01-01', 'DEMO-FS-B')
    RETURNING KundenNr INTO v_kunden_nr;

    DBMS_OUTPUT.PUT_LINE('mit KundenNr 500    -> KundenNr = ' || v_kunden_nr);

    -- Another omitted value: the sequence continues independently of 500.
    INSERT INTO Kunde (Name, Geburtsdatum, FuehrerscheinNr)
    VALUES ('Testkunde C', DATE '1990-01-01', 'DEMO-FS-C')
    RETURNING KundenNr INTO v_kunden_nr;

    DBMS_OUTPUT.PUT_LINE('ohne KundenNr       -> KundenNr = ' || v_kunden_nr);

    -- Read back the rows while they are still part of this transaction.
    DBMS_OUTPUT.PUT_LINE('Gespeicherte Testkunden vor dem Rollback:');
    FOR rec IN (
        SELECT KundenNr, Name, FuehrerscheinNr
          FROM Kunde
         WHERE FuehrerscheinNr IN ('DEMO-FS-A', 'DEMO-FS-B', 'DEMO-FS-C')
         ORDER BY KundenNr
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(
            '  KundenNr=' || rec.KundenNr ||
            ', Name=' || rec.Name ||
            ', FuehrerscheinNr=' || rec.FuehrerscheinNr
        );
    END LOOP;

    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ROLLBACK: Testkunden entfernt.');
END;
/

-- ---------------------------------------------------------------------
-- Demo 2: Business logic (branch manager)
-- ---------------------------------------------------------------------
DECLARE
    v_leiter Filiale.LeiterPersonalNr%TYPE;
BEGIN
    DBMS_OUTPUT.PUT_LINE('--- Business Logic ---');

    -- New branch without a manager.
    INSERT INTO Filiale (FilialNr, Bezeichnung, Strasse, Ort)
    VALUES (900, 'Testfiliale', 'Teststrasse 1', 'Wien');

    -- First employee of this branch: the trigger makes them manager.
    INSERT INTO Mitarbeiter
        (PersonalNr, Vorname, Nachname, Gehalt, FilialNr)
    VALUES
        (900, 'Erika', 'Muster', 3500.00, 900);

    SELECT LeiterPersonalNr
      INTO v_leiter
      FROM Filiale
     WHERE FilialNr = 900;

    DBMS_OUTPUT.PUT_LINE('nach 1. Mitarbeiter -> Leiter = ' || v_leiter);

    -- Second employee: the branch already has a manager, so it stays 900.
    INSERT INTO Mitarbeiter
        (PersonalNr, Vorname, Nachname, Gehalt, FilialNr)
    VALUES
        (901, 'Max', 'Muster', 3200.00, 900);

    SELECT LeiterPersonalNr
      INTO v_leiter
      FROM Filiale
     WHERE FilialNr = 900;

    DBMS_OUTPUT.PUT_LINE('nach 2. Mitarbeiter -> Leiter = ' || v_leiter);

    -- Read back the branch and employees while they are still uncommitted.
    DBMS_OUTPUT.PUT_LINE('Gespeicherte Testdaten vor dem Rollback:');
    FOR rec IN (
        SELECT f.FilialNr, f.LeiterPersonalNr,
               m.PersonalNr, m.Vorname, m.Nachname
          FROM Filiale f
          JOIN Mitarbeiter m ON m.FilialNr = f.FilialNr
         WHERE f.FilialNr = 900
         ORDER BY m.PersonalNr
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(
            '  Filiale=' || rec.FilialNr ||
            ', Leiter=' || rec.LeiterPersonalNr ||
            ', Mitarbeiter=' || rec.PersonalNr ||
            ' (' || rec.Vorname || ' ' || rec.Nachname || ')'
        );
    END LOOP;

    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('ROLLBACK: Testfiliale und Testmitarbeiter entfernt.');
END;
/
