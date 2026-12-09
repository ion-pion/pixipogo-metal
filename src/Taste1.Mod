MODULE Taste1;  (* Pixipogo Metal: tastatura laptopului, citita ca pe telefon (Ecran.Citeste 15 = codul, 16 = contorul, ca in Keys1).
     Scrie pe portul serial fiecare tasta: litere ca atare, Enter 1066, Del 1067, sageti 1019..1022, Esc 1111. *)
  IMPORT Out, Ecran, Ceas;
  VAR hw, u, i: INTEGER;
BEGIN
  IF Ecran.Deschide() THEN
    Ecran.Arata; hw := Ecran.Citeste(16);
    Out.String("Taste1: apasa taste"); Out.Ln;
    FOR i := 1 TO 3000 DO
      Ceas.Asteapta(20);
      IF Ecran.Citeste(16) # hw THEN
        hw := Ecran.Citeste(16); u := Ecran.Citeste(15);
        IF (u >= 32) & (u < 127) THEN Out.String("tasta "); Out.Char(CHR(u)) ELSE Out.String("cod "); Out.Int(u, 0) END;
        Out.Ln
      END
    END
  END
END Taste1.
