MODULE Motor2Demo;  (* proba pentru Motor2 (9 nov 2026): tot ce e nou in motor, intr-un joc mic.
       Scena TITLU: atingi oriunde -> scena JOC (se calibreaza inclinarea: cum tii telefonul acum = drept).
       Scena JOC:   inclini = bila se rostogoleste; atingere scurta = bila sare acolo; tragi cu degetul = o arunci;
                    tii degetul pe loc 0,6 s = bila isi schimba culoarea; sus doua butoane (zone): PAUZA si DIN NOU.
                    In pauza timpul de joc sta (si bataia); treci in spate = pauza singura.
                    Un mesaj apare la intrare si dispare singur dupa 2,5 s (alarma Dupa).
     Literele:  UI (scenele, butoanele, mesajul) · DO (動 miscarea, doar in JOC) · ON (音 sunetul) · GA (画 desenul)
       oll Motor2.Mod Motor2Demo.Mod *)

  IMPORT Ecran, Grafica, Motor2;

  CONST R = 26;
    TITLU = 0; JOC = 1;
    PAUZA = 8; DINNOU = 9; LOVIT = 10; MESAJ = 11; BATAIE = 12; CULOARE = 13;

  VAR lUi, lDo, lOn, lGa, zP, zN, al: INTEGER; zoneFacute, mesaj: BOOLEAN;
    x, y, vx, vy: REAL; k, flash, lovituri: INTEGER;
    hz, culori: ARRAY 7 OF INTEGER; fond, aur, violet, alb, buton: INTEGER;

  (* ---------- UI: scenele, butoanele, mesajul ---------- *)

  PROCEDURE Ui(ev, val: INTEGER);
    VAR w: INTEGER;
  BEGIN
    IF ev = Motor2.Scena THEN
      w := Motor2.Latime();
      IF ~zoneFacute THEN   (* prima scena: acum e fereastra, deci stiu latimea *)
        zoneFacute := TRUE;
        zP := Motor2.Zona(0, 0, w DIV 2, 100, PAUZA, 0, {JOC});
        zN := Motor2.Zona(w DIV 2, 0, w - w DIV 2, 100, DINNOU, 0, {JOC})
      END;
      IF val = JOC THEN
        Motor2.Calibreaza;
        x := FLT(w DIV 2); y := FLT(Motor2.Inaltime() DIV 2); vx := 0.0; vy := 0.0; lovituri := 0;
        mesaj := TRUE; al := Motor2.Dupa(2500, MESAJ, 0)
      END
    ELSIF ev = Motor2.Apasa THEN
      IF Motor2.ScenaAcum() = TITLU THEN Motor2.SchimbaScena(JOC) END
    ELSIF ev = PAUZA THEN Motor2.Pauza(~Motor2.InPauza())
    ELSIF ev = DINNOU THEN Motor2.Pauza(FALSE); Motor2.SchimbaScena(TITLU)
    ELSIF ev = MESAJ THEN mesaj := FALSE
    END
  END Ui;

  (* ---------- DO: miscarea (traieste doar in scena JOC) ---------- *)

  PROCEDURE Perete(p: INTEGER; viteza: REAL);
    VAR v: INTEGER;
  BEGIN
    v := FLOOR(ABS(viteza) * 9.0); IF v > 90 THEN v := 90 END;
    IF v >= 14 THEN Motor2.Pune(LOVIT, p * 100 + v) END
  END Perete;

  PROCEDURE Do(ev, val: INTEGER);
    VAR w, h: INTEGER; p: REAL;
  BEGIN
    IF ~Motor2.InPauza() THEN
      w := Motor2.Latime(); h := Motor2.Inaltime(); p := Motor2.Pas();
      IF ev = Motor2.Apasa THEN
        IF val < 0 THEN x := FLT(Motor2.X()); y := FLT(Motor2.Y()); vx := 0.0; vy := 0.0 END   (* nu pe butoane *)
      ELSIF ev = Motor2.Trage THEN
        x := x + FLT(Motor2.DX()); y := y + FLT(Motor2.DY()); vx := FLT(Motor2.DX()) * 0.8; vy := FLT(Motor2.DY()) * 0.8
      ELSIF ev = Motor2.Lung THEN
        k := (k + 1) MOD 7; Motor2.Pune(CULOARE, k)
      ELSIF ev = Motor2.Tick THEN
        IF ~Motor2.Jos() THEN   (* cat il tii cu degetul, nu cade *)
          vx := (vx - FLT(Motor2.Ix()) * 0.00012 * p) * 0.996; vy := (vy + FLT(Motor2.Iy()) * 0.00012 * p) * 0.996;
          x := x + vx * p; y := y + vy * p
        END;
        IF x < FLT(R) THEN x := FLT(R); Perete(0, vx); vx := -vx * 0.7 END;
        IF x > FLT(w - R) THEN x := FLT(w - R); Perete(2, vx); vx := -vx * 0.7 END;
        IF y < FLT(R + 100) THEN y := FLT(R + 100); Perete(4, vy); vy := -vy * 0.7 END;   (* sub butoane *)
        IF y > FLT(h - R) THEN y := FLT(h - R); Perete(6, vy); vy := -vy * 0.7 END
      END
    END
  END Do;

  (* ---------- ON: sunetul ---------- *)

  PROCEDURE On(ev, val: INTEGER);
  BEGIN
    IF ev = LOVIT THEN Ecran.Nota(hz[val DIV 100 MOD 7], 260, val MOD 100); INC(lovituri); flash := 8
    ELSIF ev = BATAIE THEN
      IF Motor2.ScenaAcum() = JOC THEN
        IF val MOD 4 = 0 THEN Ecran.Nota(131, 120, 22) ELSE Ecran.Nota(2093, 25, 6) END
      END
    ELSIF ev = CULOARE THEN Ecran.Nota(hz[val], 300, 40); Ecran.Nota(hz[val] * 2, 500, 30)
    ELSIF ev = Motor2.Apasa THEN Ecran.Nota(523, 120, 30)
    ELSIF ev = Motor2.Scena THEN
      IF val = JOC THEN Ecran.Nota(392, 200, 40); Ecran.Nota(523, 300, 40) ELSE Ecran.Nota(330, 300, 40) END
    END
  END On;

  (* ---------- GA: desenul ---------- *)

  PROCEDURE Ga(ev, val: INTEGER);
    VAR w, h, f: INTEGER;
  BEGIN
    w := Motor2.Latime(); h := Motor2.Inaltime(); f := Motor2.Fps();
    IF Motor2.ScenaAcum() = TITLU THEN
      Ecran.Umple(fond);
      Grafica.Text(40, h DIV 4, "MOTOR 2", 7, aur);
      Grafica.Text(40, h DIV 2 - 40, "INCLINI: BILA SE ROSTOGOLESTE", 2, alb);
      Grafica.Text(40, h DIV 2 - 10, "ATINGI: SARE ACOLO", 2, alb);
      Grafica.Text(40, h DIV 2 + 20, "TRAGI: O ARUNCI", 2, alb);
      Grafica.Text(40, h DIV 2 + 50, "TII PE LOC: ALTA CULOARE", 2, alb);
      IF (Motor2.TimpReal() DIV 600) MOD 2 = 0 THEN Grafica.Text(40, h DIV 2 + 120, "ATINGE ECRANUL", 3, aur) END
    ELSE
      IF (flash > 0) & ~Motor2.InPauza() THEN Ecran.Umple(violet); DEC(flash) ELSE Ecran.Umple(fond) END;
      Grafica.Dreptunghi(4, 4, w DIV 2 - 8, 92, buton); Grafica.Text(24, 36, "PAUZA", 3, aur);
      Grafica.Dreptunghi(w DIV 2 + 4, 4, w - w DIV 2 - 8, 92, buton); Grafica.Text(w DIV 2 + 24, 36, "DIN NOU", 3, aur);
      Grafica.Text(14, 116, "TIMP", 2, violet); Grafica.Numar(14 + 5 * 12, 116, Motor2.Timp() DIV 1000, 2, alb);
      Grafica.Text(14, 140, "LOVITURI", 2, violet); Grafica.Numar(14 + 9 * 12, 140, lovituri, 2, alb);
      Grafica.Text(14, 164, "FPS", 2, violet); Grafica.Numar(14 + 4 * 12, 164, f, 2, alb);
      IF mesaj THEN Grafica.Text(40, h DIV 3, "BINE AI VENIT IN JOC", 3, aur) END;
      Grafica.Cerc(FLOOR(x), FLOOR(y), R, culori[k]);
      Grafica.Inel(FLOOR(x), FLOOR(y), R + 3, aur);
      IF Motor2.InPauza() THEN Grafica.Text(w DIV 2 - 90, h DIV 2, "PAUZA", 6, alb) END
    END
  END Ga;

BEGIN
  hz[0] := 262; hz[1] := 294; hz[2] := 330; hz[3] := 349; hz[4] := 392; hz[5] := 440; hz[6] := 494;
  culori[0] := Grafica.RGB(255, 90, 90); culori[1] := Grafica.RGB(255, 170, 60); culori[2] := Grafica.RGB(250, 230, 80);
  culori[3] := Grafica.RGB(90, 230, 120); culori[4] := Grafica.RGB(70, 210, 255); culori[5] := Grafica.RGB(120, 130, 255);
  culori[6] := Grafica.RGB(230, 120, 255);
  fond := Grafica.RGB(22, 4, 42); aur := Grafica.RGB(201, 168, 94); violet := Grafica.RGB(58, 19, 102);
  alb := Grafica.RGB(240, 235, 250); buton := Grafica.RGB(40, 14, 70);
  x := 100.0; y := 300.0; vx := 0.0; vy := 0.0; k := 0; flash := 0; lovituri := 0; zoneFacute := FALSE; mesaj := FALSE; al := -1;
  lUi := Motor2.Litera("UI", Ui, {Motor2.Scena, Motor2.Apasa, PAUZA, DINNOU, MESAJ});
  lDo := Motor2.Litera("DO", Do, {Motor2.Tick, Motor2.Apasa, Motor2.Trage, Motor2.Lung});
  Motor2.InScene(lDo, {JOC});
  lOn := Motor2.Litera("ON", On, {LOVIT, BATAIE, CULOARE, Motor2.Apasa, Motor2.Scena});
  lGa := Motor2.Litera("GA", Ga, {Motor2.Tick});
  Motor2.Ritm(BATAIE, 500);
  Motor2.Ruleaza
END Motor2Demo.
