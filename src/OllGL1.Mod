MODULE OllGL1;  (* GL 1 (5 nov 2026): primul desen al placii grafice din Oberon. Cubul Z7: 7 x 7 x 7 cubulete
     (343 de cuburi, 4116 triunghiuri pe cadru), colorate pe diagonale in cele 7 culori ale notelor.
     Tragi cu degetul = il rotesti (si dupa ce ridici degetul se mai invarte putin); o atingere scurta = cubul
     se desface (sau se strange la loc), cu un acord. Bara aurie de sus: cat lucreaza Oberon pe cadru (ms x 6).
     Merge doar cu fereastra noua (ecran-gl1.dex in unelte), altfel se vede negru.
     Pornire:  oll OllGL.Mod OllGL1.Mod   sau  ollapk OllGL.Mod OllGL1.Mod "GL 1" *)

  IMPORT Ecran, Ceas, Math, OllGL;

  VAR yaw, pitch, vyaw, vpitch, desfacut, tinta, dist, pas: REAL;
    x, y, px, py, sx, sy, t0, tUltim, t, atingeri, apasat, ms: INTEGER; mutat: BOOLEAN;
    culori: ARRAY 7 OF INTEGER;

  PROCEDURE Deseneaza;
    VAR i, j, k: INTEGER; cp, sp, ex, ey, ez: REAL;
  BEGIN
    OllGL.Incepe(OllGL.RGB(16, 6, 30));
    cp := Math.cos(pitch); sp := Math.sin(pitch);
    ex := dist * cp * Math.sin(yaw); ey := dist * sp; ez := dist * cp * Math.cos(yaw);
    OllGL.Camera(ex, ey, ez, 0.0, 0.0, 0.0, 50.0);
    OllGL.Ceata(dist - 4.0, dist + 16.0);
    FOR i := 0 TO 6 DO
      FOR j := 0 TO 6 DO
        FOR k := 0 TO 6 DO
          OllGL.Cub(FLT(i - 3) * desfacut, FLT(j - 3) * desfacut, FLT(k - 3) * desfacut, 0.82, culori[(i + j + k) MOD 7])
        END
      END
    END;
    OllGL.Dreptunghi2D(20, 20, ms * 6 + 2, 8, OllGL.RGB(201, 168, 94));
    OllGL.Arata
  END Deseneaza;

  PROCEDURE Acord;   (* Do major, la desfacere; La minor, la strangere *)
  BEGIN
    IF tinta > 1.2 THEN Ecran.Nota(262, 900, 40); Ecran.Nota(330, 900, 34); Ecran.Nota(392, 900, 30); Ecran.Nota(523, 1200, 26)
    ELSE Ecran.Nota(220, 900, 40); Ecran.Nota(262, 900, 34); Ecran.Nota(330, 900, 30); Ecran.Nota(440, 1200, 26)
    END
  END Acord;

BEGIN
  culori[0] := OllGL.RGB(255, 80, 80); culori[1] := OllGL.RGB(255, 160, 40); culori[2] := OllGL.RGB(255, 230, 60);
  culori[3] := OllGL.RGB(90, 240, 110); culori[4] := OllGL.RGB(60, 220, 255); culori[5] := OllGL.RGB(110, 120, 255);
  culori[6] := OllGL.RGB(230, 110, 255);
  yaw := 0.6; pitch := 0.45; vyaw := 0.004; vpitch := 0.0; desfacut := 1.0; tinta := 1.0; dist := 22.0; ms := 0;
  mutat := FALSE; px := 0; py := 0; sx := 0; sy := 0;
  IF Ecran.Deschide() THEN
    tUltim := Ceas.Ms(); atingeri := Ecran.Citeste(3); apasat := 0;
    WHILE Ecran.Deschis() DO
      t0 := Ceas.Ms(); pas := FLT(t0 - tUltim) / 16.0; tUltim := t0;
      IF pas > 3.0 THEN pas := 3.0 END; IF pas < 0.2 THEN pas := 0.2 END;
      IF Ecran.Citeste(0) # 0 THEN
        x := Ecran.Citeste(1); y := Ecran.Citeste(2);
        IF (Ecran.Citeste(3) # atingeri) OR (apasat = 0) THEN   (* deget nou *)
          atingeri := Ecran.Citeste(3); px := x; py := y; sx := x; sy := y; mutat := FALSE
        ELSE
          vyaw := -FLT(x - px) * 0.01; vpitch := FLT(y - py) * 0.01;
          yaw := yaw + vyaw; pitch := pitch + vpitch; px := x; py := y;
          IF ABS(x - sx) + ABS(y - sy) > 12 THEN mutat := TRUE END
        END;
        apasat := 1
      ELSE
        IF (apasat = 1) & ~mutat THEN   (* o atingere scurta *)
          IF tinta < 1.2 THEN tinta := 1.75 ELSE tinta := 1.0 END;
          Acord
        END;
        apasat := 0;
        yaw := yaw + vyaw * pas; pitch := pitch + vpitch * pas;
        vyaw := vyaw + (0.004 - vyaw) * 0.03 * pas; vpitch := vpitch * (1.0 - 0.05 * pas)
      END;
      IF pitch > 1.4 THEN pitch := 1.4 ELSIF pitch < -1.4 THEN pitch := -1.4 END;
      desfacut := desfacut + (tinta - desfacut) * 0.08 * pas;
      Deseneaza;
      ms := Ceas.Ms() - t0;
      t := 16 - ms; IF t > 0 THEN Ceas.Asteapta(t) END
    END
  END
END OllGL1.
