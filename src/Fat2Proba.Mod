MODULE Fat2Proba;  (* proba pentru Fat2 (30 nov 2026): monteaza stickul, listeaza, citeste limine.conf,
     face dosarul PIXIPOGO si scrie in el: jurnal.txt (10000 de octeti, mai multi clusteri), un fisier cu nume lung,
     clock.txt de doua ori (rescriere), apoi le citeste inapoi. A doua rulare arata ce a ramas de la prima. *)

  IMPORT Out, Fat2;

  VAR h, i, n, b: INTEGER; ok: BOOLEAN;

  PROCEDURE ScrieText(cale, t: ARRAY OF CHAR);
    VAR h, i: INTEGER;
  BEGIN
    h := Fat2.Creeaza(cale); i := 0;
    WHILE (i < LEN(t)) & (t[i] # 0X) DO Fat2.Scrie(h, ORD(t[i])); INC(i) END;
    Fat2.Scrie(h, 10); Fat2.Inchide(h)
  END ScrieText;

  PROCEDURE Arata(cale: ARRAY OF CHAR);
    VAR h, b: INTEGER;
  BEGIN
    Out.String(cale); Out.String(": ");
    h := Fat2.Deschide(cale);
    IF h < 0 THEN Out.String("(nu exista)"); Out.Ln
    ELSE b := Fat2.Citeste(h); WHILE b >= 0 DO Out.Char(CHR(b)); b := Fat2.Citeste(h) END; Fat2.Inchide(h)
    END
  END Arata;

BEGIN
  Out.String("Fat2Proba: fisiere pe stick din Oberon"); Out.Ln;
  IF Fat2.Monteaza() THEN
    Out.String("radacina:"); Out.Ln; Fat2.Lista("");
    Out.String("PIXIPOGO (de data trecuta):"); Out.Ln; Fat2.Lista("PIXIPOGO");
    Arata("limine.conf");
    ok := Fat2.FaDosar("PIXIPOGO"); Out.String("dosar PIXIPOGO: "); IF ok THEN Out.String("da") ELSE Out.String("NU") END; Out.Ln;
    h := Fat2.Creeaza("PIXIPOGO/jurnal.txt");
    FOR i := 0 TO 9999 DO IF i MOD 50 = 49 THEN Fat2.Scrie(h, 10) ELSE Fat2.Scrie(h, ORD("a") + i MOD 26) END END;
    Fat2.Inchide(h);
    ScrieText("PIXIPOGO/Nota cu nume lung.txt", "nume lung: merge");
    ScrieText("PIXIPOGO/clock.txt", "2026 11 30 15 30 0 0");
    ScrieText("PIXIPOGO/clock.txt", "rescris: merge");
    h := Fat2.Deschide("pixipogo/JURNAL.TXT"); n := 0; b := Fat2.Citeste(h);
    WHILE b >= 0 DO INC(n); b := Fat2.Citeste(h) END; Fat2.Inchide(h);
    Out.String("jurnal.txt citit inapoi: "); Out.Int(n, 0); Out.String(" octeti"); IF n = 10000 THEN Out.String("  OK") END; Out.Ln;
    Arata("PIXIPOGO/Nota cu nume lung.txt");
    Arata("PIXIPOGO/clock.txt");
    Out.String("PIXIPOGO acum:"); Out.Ln; Fat2.Lista("PIXIPOGO")
  END
END Fat2Proba.
