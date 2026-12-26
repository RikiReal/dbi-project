-- =====================================================================
-- Database triggers for Oracle Database (PL/SQL)
-- Run after create.sql and insert.sql.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Auto-increment for Kunde.KundenNr
--
-- Oracle row-level triggers cannot query the table they are firing on
-- (otherwise ORA-04091 "table is mutating" is raised). Therefore the
-- next number comes from a sequence. The trigger assigns it only when
-- the caller did not supply a KundenNr.
--
-- The seed data currently ends at KundenNr 80, so the sequence starts
-- at 81. Adjust START WITH if the seed data changes.
-- ---------------------------------------------------------------------
CREATE SEQUENCE seq_kunde
    START WITH 81
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

CREATE OR REPLACE TRIGGER trg_kunde_autoincrement
BEFORE INSERT ON Kunde
FOR EACH ROW
BEGIN
    IF :NEW.KundenNr IS NULL THEN
        :NEW.KundenNr := seq_kunde.NEXTVAL;
    END IF;
END;
/

-- ---------------------------------------------------------------------
-- 2. Business logic: first employee of a branch becomes its manager
--
-- When an employee is inserted, check whether their branch currently
-- has no manager. If so, the new employee is stored as that branch's
-- LeiterPersonalNr in Filiale. If the branch already has a manager,
-- nothing is changed.
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_filiale_erster_leiter
AFTER INSERT ON Mitarbeiter
FOR EACH ROW
DECLARE
    v_filiale_ohne_leiter NUMBER;
BEGIN
    SELECT COUNT(*)
      INTO v_filiale_ohne_leiter
      FROM Filiale
     WHERE FilialNr = :NEW.FilialNr
       AND LeiterPersonalNr IS NULL;

    IF v_filiale_ohne_leiter = 1 THEN
        UPDATE Filiale
           SET LeiterPersonalNr = :NEW.PersonalNr
         WHERE FilialNr = :NEW.FilialNr
           AND LeiterPersonalNr IS NULL;
    END IF;
END;
/
