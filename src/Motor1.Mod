MODULE Motor1;  (* MOTOR 1 (9 nov 2026), Pion: un motor de joc in care modulele sunt "litere" (cate un kanji)
     si vorbesc doar prin evenimente, ca in TRON (µT-Kernel): flaguri de evenimente, ceasuri ciclice, o cutie de mesaje.
     Nu stie nimic de vreun joc anume. Pentru OLL v9.1 (Byz7 4).

   Cum se foloseste (vezi Motor1Demo.Mod):
     1. fiecare litera se inscrie cu  l := Motor1.Litera("DO", Do, {Motor1.Tick, Lovit});
        Do e o procedura (ev, val: INTEGER): motorul o trezeste doar pentru evenimentele din multimea ei.
     2. o litera nu cheama alta litera: spune ce s-a intamplat cu  Motor1.Pune(Lovit, val)  (tuturor celor care asculta)
        sau  Motor1.Spre(l, ev, val)  (doar uneia).
     3. ritmuri (ca ceasurile ciclice din TRON):  Motor1.Ritm(Bataie, 500)  = evenimentul Bataie la fiecare 500 ms.
     4. Motor1.Ruleaza  deschide fereastra si tine bucla de cadre pana o inchizi.

   Intr-un cadru (cam 16 ms):
     intrarea (degetul, inclinarea, fundalul) devine evenimente -> ritmurile care au venit -> Tick ->
     se livreaza tot ce e in cutie, in ordine; ce pun literele cat sunt trezite se livreaza tot in cadrul asta.
     Literele sunt trezite in ordinea in care s-au inscris: inscrie-o pe cea care deseneaza ultima.

   Evenimentele 0..7 sunt ale motorului, 8..31 ale jocului (Motor1.Primul = 8). *)

  IMPORT Out, Ceas, Ecran;

  CONST
    ML = 32;     (* cate litere *)
    MQ = 512;    (* cutia de mesaje *)
    MR = 16;     (* cate ritmuri *)
    MaxLivrari = 4000;   (* intr-un cadru; peste asta e o bucla intre litere *)
    (* evenimentele motorului *)
    Tick* = 0;     (* in fiecare cadru; val = numarul cadrului *)
    Atinge* = 1;   (* degetul a atins ecranul; X(), Y() *)
    Ridica* = 2;   (* degetul s-a ridicat *)
    Trage* = 3;    (* degetul s-a miscat pe ecran *)
    Fundal* = 4;   (* val 1: aplicatia a trecut in spate; val 0: a revenit *)
    Scena* = 5;    (* val = scena noua (dupa SchimbaScena) *)
    Primul* = 8;   (* primul eveniment al jocului *)

  TYPE Handler* = PROCEDURE (ev, val: INTEGER);

  VAR
    nl: INTEGER;
    nume: ARRAY ML, 16 OF CHAR;
    asc: ARRAY ML OF SET;          (* la ce evenimente se trezeste fiecare litera *)
    hp: ARRAY ML OF Handler;
    trez: ARRAY ML OF INTEGER;     (* de cate ori a fost trezita *)
    qe, qv, qd: ARRAY MQ OF INTEGER; qa, qn, pierdute: INTEGER;   (* qd = -1: tuturor celor care asculta *)
    rev, rper, rurm: ARRAY MR OF INTEGER; nr: INTEGER;
    w, h, x, y, x0, y0, gx, gy, gz, tStart, tAcum, tUltim, cadru, scena, atingeri, fundal: INTEGER;
    jos, josInainte, stop, arat, jurnal: BOOLEAN;
    pas: REAL;

  (* ---------- literele ---------- *)

  PROCEDURE Litera*(n: ARRAY OF CHAR; p: Handler; ev: SET): INTEGER;   (* -1 = sunt deja ML litere *)
    VAR i, l: INTEGER;
  BEGIN
    l := -1;
    IF nl < ML THEN
      l := nl; INC(nl);
      i := 0; WHILE (i < 15) & (n[i] # 0X) DO nume[l, i] := n[i]; INC(i) END; nume[l, i] := 0X;
      hp[l] := p; asc[l] := ev; trez[l] := 0
    END;
    RETURN l
  END Litera;

  PROCEDURE Asculta*(l, ev: INTEGER);   (* litera l se trezeste si la ev *)
  BEGIN IF (l >= 0) & (l < nl) THEN INCL(asc[l], ev) END
  END Asculta;

  PROCEDURE Ignora*(l, ev: INTEGER);    (* litera l nu se mai trezeste la ev *)
  BEGIN IF (l >= 0) & (l < nl) THEN EXCL(asc[l], ev) END
  END Ignora;

  PROCEDURE Litere*(): INTEGER;
  BEGIN RETURN nl
  END Litere;

  PROCEDURE Treziri*(l: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN r := 0; IF (l >= 0) & (l < nl) THEN r := trez[l] END; RETURN r
  END Treziri;

  PROCEDURE Nume*(l: INTEGER; VAR s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0;
    IF (l >= 0) & (l < nl) THEN WHILE (i < LEN(s) - 1) & (nume[l, i] # 0X) DO s[i] := nume[l, i]; INC(i) END END;
    s[i] := 0X
  END Nume;

  (* ---------- cutia de mesaje ---------- *)

  PROCEDURE Pune0(ev, val, d: INTEGER);
    VAR k: INTEGER;
  BEGIN
    IF (ev < 0) OR (ev > 31) THEN INC(pierdute)
    ELSIF qn = MQ THEN INC(pierdute)
    ELSE k := (qa + qn) MOD MQ; qe[k] := ev; qv[k] := val; qd[k] := d; INC(qn)
    END
  END Pune0;

  PROCEDURE Pune*(ev, val: INTEGER);   (* tuturor literelor care asculta ev *)
  BEGIN Pune0(ev, val, -1)
  END Pune;

  PROCEDURE Spre*(l, ev, val: INTEGER);   (* doar literei l (chiar daca nu asculta ev) *)
  BEGIN IF (l >= 0) & (l < nl) THEN Pune0(ev, val, l) ELSE INC(pierdute) END
  END Spre;

  PROCEDURE Pierdute*(): INTEGER;   (* mesaje care n-au incaput in cutie sau au avut eveniment gresit *)
  BEGIN RETURN pierdute
  END Pierdute;

  PROCEDURE Jurnal*(da: BOOLEAN);   (* scrie in terminal fiecare eveniment livrat (in afara de Tick) *)
  BEGIN jurnal := da
  END Jurnal;

  PROCEDURE Scrie(ev, val, l: INTEGER);
  BEGIN
    Out.Int(cadru, 6); Out.String("  ev "); Out.Int(ev, 2); Out.String(" val "); Out.Int(val, 1);
    Out.String(" -> "); Out.String(nume[l]); Out.Ln
  END Scrie;

  PROCEDURE Livreaza;   (* tot ce e in cutie, in ordine; si ce se pune intre timp *)
    VAR n, e, v, d, l: INTEGER;
  BEGIN
    n := 0;
    WHILE (qn > 0) & (n < MaxLivrari) DO
      e := qe[qa]; v := qv[qa]; d := qd[qa]; qa := (qa + 1) MOD MQ; DEC(qn); INC(n);
      IF d >= 0 THEN
        INC(trez[d]); IF jurnal & (e # Tick) THEN Scrie(e, v, d) END; hp[d](e, v)
      ELSE
        FOR l := 0 TO nl - 1 DO
          IF e IN asc[l] THEN INC(trez[l]); IF jurnal & (e # Tick) THEN Scrie(e, v, l) END; hp[l](e, v) END
        END
      END
    END;
    IF qn > 0 THEN   (* literele se trezesc una pe alta la nesfarsit: ce a ramas se arunca *)
      pierdute := pierdute + qn; qn := 0;
      Out.String("Motor1: prea multe evenimente intr-un cadru (bucla intre litere?)"); Out.Ln
    END
  END Livreaza;

  (* ---------- ritmurile (ceasuri ciclice) ---------- *)

  PROCEDURE Ritm*(ev, perioada: INTEGER);   (* ev la fiecare perioada ms; val = a cata oara *)
  BEGIN
    IF (nr < MR) & (perioada > 0) THEN rev[nr] := ev; rper[nr] := perioada; rurm[nr] := perioada; INC(nr) END
  END Ritm;

  PROCEDURE Ritmuri;
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO nr - 1 DO
      IF tAcum >= rurm[i] THEN
        Pune(rev[i], rurm[i] DIV rper[i]);
        rurm[i] := rurm[i] + rper[i];
        IF rurm[i] <= tAcum THEN rurm[i] := tAcum + rper[i] END   (* dupa o pauza lunga nu recupereaza tot *)
      END
    END
  END Ritmuri;

  (* ---------- intrarea ---------- *)

  PROCEDURE Intrare;
    VAR c, f: INTEGER; nou: BOOLEAN;
  BEGIN
    gx := Ecran.Citeste(7); gy := Ecran.Citeste(8); gz := Ecran.Citeste(9);
    jos := Ecran.Citeste(0) # 0;
    c := Ecran.Citeste(3); nou := c # atingeri; atingeri := c;
    IF jos OR nou THEN x := Ecran.Citeste(1); y := Ecran.Citeste(2) END;
    IF nou THEN Pune(Atinge, 0); x0 := x; y0 := y
    ELSIF jos & josInainte & ((x # x0) OR (y # y0)) THEN Pune(Trage, 0); x0 := x; y0 := y
    END;
    IF ~jos & (josInainte OR nou) THEN Pune(Ridica, 0) END;   (* si o atingere scurta, intre doua cadre *)
    josInainte := jos;
    f := Ecran.Citeste(17); IF f # 0 THEN f := 1 END;
    IF f # fundal THEN fundal := f; Pune(Fundal, f) END
  END Intrare;

  (* ---------- ce afla literele ---------- *)

  PROCEDURE X*(): INTEGER;  BEGIN RETURN x END X;
  PROCEDURE Y*(): INTEGER;  BEGIN RETURN y END Y;
  PROCEDURE Jos*(): BOOLEAN;  BEGIN RETURN jos END Jos;
  PROCEDURE Gx*(): INTEGER;  BEGIN RETURN gx END Gx;   (* gravitatia, in miimi de m/s2 *)
  PROCEDURE Gy*(): INTEGER;  BEGIN RETURN gy END Gy;
  PROCEDURE Gz*(): INTEGER;  BEGIN RETURN gz END Gz;
  PROCEDURE Latime*(): INTEGER;  BEGIN RETURN w END Latime;
  PROCEDURE Inaltime*(): INTEGER;  BEGIN RETURN h END Inaltime;
  PROCEDURE Pas*(): REAL;  BEGIN RETURN pas END Pas;   (* 1.0 = un cadru de 16 ms *)
  PROCEDURE Timp*(): INTEGER;  BEGIN RETURN tAcum END Timp;   (* ms de la pornire *)
  PROCEDURE Cadru*(): INTEGER;  BEGIN RETURN cadru END Cadru;
  PROCEDURE ScenaAcum*(): INTEGER;  BEGIN RETURN scena END ScenaAcum;

  PROCEDURE SchimbaScena*(s: INTEGER);
  BEGIN scena := s; Pune(Scena, s)
  END SchimbaScena;

  PROCEDURE Arat*;   (* cadrul a fost deja trimis (de exemplu de placa grafica): motorul nu mai cheama Ecran.Arata *)
  BEGIN arat := TRUE
  END Arat;

  PROCEDURE Opreste*;
  BEGIN stop := TRUE
  END Opreste;

  (* ---------- bucla ---------- *)

  PROCEDURE Ruleaza*;
    VAR f0, k: INTEGER;
  BEGIN
    IF ~Ecran.Deschide() THEN Out.String("Motor1: fereastra nu s-a deschis (merge in Byz7 2 sau mai nou)"); Out.Ln
    ELSE
      w := Ecran.Latime(); h := Ecran.Inaltime();
      atingeri := Ecran.Citeste(3); josInainte := FALSE; fundal := 0;
      tStart := Ceas.Ms(); tUltim := tStart; cadru := 0; stop := FALSE;
      Out.String("Motor1: "); Out.Int(nl, 0); Out.String(" litere, fereastra "); Out.Int(w, 0); Out.String(" x ");
      Out.Int(h, 0); Out.Ln; Out.Flush;
      WHILE ~stop & Ecran.Deschis() DO
        f0 := Ceas.Ms(); pas := FLT(f0 - tUltim) / 16.0; tUltim := f0; tAcum := f0 - tStart;
        IF pas > 3.0 THEN pas := 3.0 END; IF pas < 0.2 THEN pas := 0.2 END;
        arat := FALSE;
        Intrare; Ritmuri; Pune(Tick, cadru); Livreaza;
        IF ~arat THEN Ecran.Arata END;
        INC(cadru);
        k := 16 - (Ceas.Ms() - f0); IF k > 0 THEN Ceas.Asteapta(k) END
      END;
      Out.String("Motor1: gata dupa "); Out.Int(cadru, 0); Out.String(" cadre; mesaje pierdute: "); Out.Int(pierdute, 0); Out.Ln;
      FOR k := 0 TO nl - 1 DO
        Out.String("  "); Out.String(nume[k]); Out.String(" trezita de "); Out.Int(trez[k], 0); Out.String(" ori"); Out.Ln
      END
    END
  END Ruleaza;

BEGIN
  nl := 0; qa := 0; qn := 0; pierdute := 0; nr := 0; scena := 0; jurnal := FALSE; arat := FALSE; stop := FALSE;
  pas := 1.0; jos := FALSE; josInainte := FALSE; x := 0; y := 0; x0 := 0; y0 := 0; cadru := 0; tAcum := 0
END Motor1.
