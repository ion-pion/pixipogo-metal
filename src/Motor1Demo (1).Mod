MODULE Motor1Demo;  (* proba pentru Motor1 (9 nov 2026): bila din OllBila, dar facuta din cinci litere
     care nu se cheama una pe alta; vorbesc doar prin evenimente.
       DO  (動, miscarea)   asculta Tick, Atinge   -> bila cade dupa inclinare; atingi = sare acolo; peretele -> Lovit
       ON  (音, sunetul)    asculta Lovit, Bataie, Atinge  -> notele
       HI  (光, lumina)     asculta Lovit          -> ecranul clipeste in culoarea peretelui
       UR  (鱗, solzii)     asculta Lovit          -> numara loviturile; la fiecare 7 -> Solz
       GA  (画, imaginea)   asculta Tick, Solz     -> deseneaza tot (inscrisa ultima)
     Ritmul Bataie: la fiecare 500 ms (ca un ceas ciclic din TRON).
       oll Motor1.Mod Motor1Demo.Mod *)

  IMPORT Ecran, Grafica, Motor1;

  CONST R = 26;
    Lovit = 8;       (* = Motor1.Primul; val = peretele (0..6) * 100 + taria (0..90) *)
    Bataie = 9;      (* val = a cata bataie *)
    Solz = 10;       (* val = cate solzi *)

  VAR lDo, lOn, lHi, lUr, lGa: INTEGER;
    x, y, vx, vy: REAL; k, flash, flashC, lovituri, solzi, bataie: INTEGER;
    hz, culori: ARRAY 7 OF INTEGER; fond, aur, violet, alb: INTEGER;

  (* ---------- DO: miscarea ---------- *)

  PROCEDURE Perete(p: INTEGER; viteza: REAL);
    VAR v: INTEGER;
  BEGIN
    v := FLOOR(ABS(viteza) * 9.0); IF v > 90 THEN v := 90 END;
    IF v >= 14 THEN Motor1.Pune(Lovit, p * 100 + v) END   (* sprijinit de perete = liniste *)
  END Perete;

  PROCEDURE Do(ev, val: INTEGER);
    VAR w, h: INTEGER; p: REAL;
  BEGIN
    w := Motor1.Latime(); h := Motor1.Inaltime(); p := Motor1.Pas();
    IF ev = Motor1.Atinge THEN
      x := FLT(Motor1.X()); y := FLT(Motor1.Y()); vx := 0.0; vy := 0.0
    ELSIF ev = Motor1.Tick THEN
      IF x < 0.0 THEN x := FLT(w DIV 2); y := FLT(h DIV 2) END;   (* primul cadru *)
      vx := (vx - FLT(Motor1.Gx()) * 0.00012 * p) * 0.996; vy := (vy + FLT(Motor1.Gy()) * 0.00012 * p) * 0.996;
      x := x + vx * p; y := y + vy * p;
      IF x < FLT(R) THEN x := FLT(R); Perete(0, vx); vx := -vx * 0.7 END;
      IF x > FLT(w - R) THEN x := FLT(w - R); Perete(2, vx); vx := -vx * 0.7 END;
      IF y < FLT(R) THEN y := FLT(R); Perete(4, vy); vy := -vy * 0.7 END;
      IF y > FLT(h - R) THEN y := FLT(h - R); Perete(6, vy); vy := -vy * 0.7 END
    END
  END Do;

  (* ---------- ON: sunetul ---------- *)

  PROCEDURE On(ev, val: INTEGER);
  BEGIN
    IF ev = Lovit THEN Ecran.Nota(hz[val DIV 100 MOD 7], 260, val MOD 100)
    ELSIF ev = Bataie THEN
      IF val MOD 4 = 0 THEN Ecran.Nota(131, 120, 22) ELSE Ecran.Nota(2093, 25, 6) END
    ELSIF ev = Motor1.Atinge THEN k := (k + 1) MOD 7; Ecran.Nota(hz[k], 400, 50)
    END
  END On;

  (* ---------- HI: lumina ---------- *)

  PROCEDURE Hi(ev, val: INTEGER);
  BEGIN
    IF ev = Lovit THEN flash := 8; flashC := culori[val DIV 100 MOD 7] END
  END Hi;

  (* ---------- UR: solzii ---------- *)

  PROCEDURE Ur(ev, val: INTEGER);
  BEGIN
    IF ev = Lovit THEN
      INC(lovituri);
      IF lovituri MOD 7 = 0 THEN INC(solzi); Motor1.Pune(Solz, solzi) END
    END
  END Ur;

  (* ---------- GA: imaginea ---------- *)

  PROCEDURE Rand(l, yy: INTEGER);   (* o litera si de cate ori a fost trezita *)
    VAR s: ARRAY 16 OF CHAR;
  BEGIN
    Motor1.Nume(l, s); Grafica.Text(14, yy, s, 2, aur); Grafica.Numar(14 + 4 * 12, yy, Motor1.Treziri(l), 2, alb)
  END Rand;

  PROCEDURE Ga(ev, val: INTEGER);
    VAR w, h, l: INTEGER;
  BEGIN
    IF ev = Solz THEN Ecran.Nota(1046, 500, 40); Ecran.Nota(1318, 700, 30)
    ELSIF ev = Motor1.Tick THEN
      w := Motor1.Latime(); h := Motor1.Inaltime();
      IF flash > 0 THEN Ecran.Umple(flashC); DEC(flash) ELSE Ecran.Umple(fond) END;
      Grafica.Dreptunghi(0, 0, w, 3, violet); Grafica.Dreptunghi(0, h - 3, w, 3, violet);
      Grafica.Dreptunghi(0, 0, 3, h, violet); Grafica.Dreptunghi(w - 3, 0, 3, h, violet);
      Grafica.Text(14, 14, "MOTOR 1", 3, aur);
      Grafica.Text(14, 50, "LOVITURI", 2, violet); Grafica.Numar(14 + 9 * 12, 50, lovituri, 2, alb);
      Grafica.Text(14, 74, "SOLZI", 2, violet); Grafica.Numar(14 + 9 * 12, 74, solzi, 2, alb);
      FOR l := 0 TO Motor1.Litere() - 1 DO Rand(l, 110 + l * 24) END;
      IF (Motor1.Timp() DIV 500) MOD 2 = 0 THEN Grafica.Cerc(w - 30, 30, 8, aur) END;   (* bataia se vede *)
      Grafica.Cerc(FLOOR(x), FLOOR(y), R, culori[k]);
      Grafica.Inel(FLOOR(x), FLOOR(y), R + 3, aur)
    END
  END Ga;

BEGIN
  hz[0] := 262; hz[1] := 294; hz[2] := 330; hz[3] := 349; hz[4] := 392; hz[5] := 440; hz[6] := 494;
  culori[0] := Grafica.RGB(120, 30, 40); culori[1] := Grafica.RGB(120, 70, 20); culori[2] := Grafica.RGB(110, 100, 20);
  culori[3] := Grafica.RGB(30, 100, 50); culori[4] := Grafica.RGB(20, 90, 120); culori[5] := Grafica.RGB(50, 50, 130);
  culori[6] := Grafica.RGB(100, 40, 120);
  fond := Grafica.RGB(22, 4, 42); aur := Grafica.RGB(201, 168, 94); violet := Grafica.RGB(58, 19, 102);
  alb := Grafica.RGB(240, 235, 250);
  x := -1.0; y := -1.0; vx := 0.0; vy := 0.0; k := 0; flash := 0; lovituri := 0; solzi := 0; bataie := 0;
  lDo := Motor1.Litera("DO", Do, {Motor1.Tick, Motor1.Atinge});
  lOn := Motor1.Litera("ON", On, {Lovit, Bataie, Motor1.Atinge});
  lHi := Motor1.Litera("HI", Hi, {Lovit});
  lUr := Motor1.Litera("UR", Ur, {Lovit});
  lGa := Motor1.Litera("GA", Ga, {Motor1.Tick, Solz});
  Motor1.Ritm(Bataie, 500);
  Motor1.Ruleaza
END Motor1Demo.
