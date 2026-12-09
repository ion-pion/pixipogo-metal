MODULE OllGL;  (* GL 1 (5 nov 2026): placa grafica a telefonului, din Oberon (OLL, Byz7 4).
     Nu e nimic nou in compilator: cadrul nu mai e o poza, ci o lista de triunghiuri scrisa cu Ecran.Pune in
     aceeasi memorie; fereastra noua (ecran-gl1.dex) recunoaste semnul GL3 din primul "pixel" si o da placii
     grafice (OpenGL ES 2), cu adancime, lumina si ceata. Fara fereastra noua, se vede doar un cadru negru.
     Cum se foloseste, la fiecare cadru:
       OllGL.Incepe(fond);  OllGL.Camera(ochi x y z, tinta x y z, unghi);  [OllGL.Ceata(de, pana)]
       OllGL.Triunghi(...) / Patrat(...) / Cub(...)        (* in lume: metri, y in sus *)
       OllGL.Triunghi2D(...) / Dreptunghi2D(...)            (* peste, in pixelii ecranului, fara adancime *)
       OllGL.Arata
     Culorile: Grafica.RGB(r, g, b) sau OllGL.RGB(r, g, b). *)

  IMPORT Ecran;

  CONST SEMN = 3361863;   (* 00334C47H: "GL3", cu alfa 0 (o culoare din RGB are alfa 255) *)
    M2 = 2000;            (* cate triunghiuri 2D intr-un cadru *)

  VAR w, h, cap, n3, n2, fond: INTEGER;
    ox, oy, oz, tx, ty, tz, fov, cde, cpana, amb: REAL;
    t2: ARRAY 14000 OF INTEGER;

  PROCEDURE RGB*(r, g, b: INTEGER): INTEGER;   (* ca Grafica.RGB *)
  BEGIN RETURN r MOD 256 + 256 * (g MOD 256) + 65536 * (b MOD 256) - 16777216
  END RGB;

  PROCEDURE Pune(i, v: INTEGER);   (* al i-lea INTEGER al cadrului *)
  BEGIN Ecran.Pune(i MOD w, i DIV w, v)
  END Pune;

  PROCEDURE Mii(x: REAL): INTEGER;
  BEGIN RETURN FLOOR(x * 1000.0 + 0.5)
  END Mii;

  PROCEDURE Incepe*(culoareFond: INTEGER);   (* un cadru nou *)
  BEGIN
    w := Ecran.Latime(); h := Ecran.Inaltime(); IF w < 1 THEN w := 1 END; IF h < 1 THEN h := 1 END; cap := w * h;
    n3 := 0; n2 := 0; fond := culoareFond
  END Incepe;

  PROCEDURE Camera*(x, y, z, x1, y1, z1, unghi: REAL);   (* ochiul, unde se uita, unghiul de vedere (grade) *)
  BEGIN ox := x; oy := y; oz := z; tx := x1; ty := y1; tz := z1; fov := unghi
  END Camera;

  PROCEDURE Ceata*(de, pana: REAL);   (* de la ce departare incepe si unde se pierde totul in fond; 0, 0 = fara *)
  BEGIN cde := de; cpana := pana
  END Ceata;

  PROCEDURE Lumina*(f: REAL);   (* cat se vede o fata din umbra: 0.1 .. 1 (de obicei 0.35) *)
  BEGIN amb := f
  END Lumina;

  PROCEDURE Triunghi*(x0, y0, z0, x1, y1, z1, x2, y2, z2: REAL; c: INTEGER);
    VAR b: INTEGER;
  BEGIN
    b := 64 + n3 * 10;
    IF b + 10 + n2 * 7 <= cap THEN
      Pune(b, Mii(x0)); Pune(b + 1, Mii(y0)); Pune(b + 2, Mii(z0));
      Pune(b + 3, Mii(x1)); Pune(b + 4, Mii(y1)); Pune(b + 5, Mii(z1));
      Pune(b + 6, Mii(x2)); Pune(b + 7, Mii(y2)); Pune(b + 8, Mii(z2));
      Pune(b + 9, c); INC(n3)
    END
  END Triunghi;

  PROCEDURE Patrat*(x0, y0, z0, x1, y1, z1, x2, y2, z2, x3, y3, z3: REAL; c: INTEGER);   (* patru colturi, pe rand *)
  BEGIN
    Triunghi(x0, y0, z0, x1, y1, z1, x2, y2, z2, c);
    Triunghi(x0, y0, z0, x2, y2, z2, x3, y3, z3, c)
  END Patrat;

  PROCEDURE Cub*(x, y, z, lat: REAL; c: INTEGER);   (* un cub cu mijlocul in (x, y, z) *)
    VAR a, b, d, e, f, g: REAL;
  BEGIN
    a := x - lat / 2.0; b := x + lat / 2.0; d := y - lat / 2.0; e := y + lat / 2.0; f := z - lat / 2.0; g := z + lat / 2.0;
    Patrat(a, d, g, b, d, g, b, e, g, a, e, g, c);   (* fata *)
    Patrat(b, d, f, a, d, f, a, e, f, b, e, f, c);   (* spatele *)
    Patrat(a, d, f, a, d, g, a, e, g, a, e, f, c);   (* stanga *)
    Patrat(b, d, g, b, d, f, b, e, f, b, e, g, c);   (* dreapta *)
    Patrat(a, e, g, b, e, g, b, e, f, a, e, f, c);   (* sus *)
    Patrat(a, d, f, b, d, f, b, d, g, a, d, g, c)    (* jos *)
  END Cub;

  PROCEDURE Triunghi2D*(x0, y0, x1, y1, x2, y2, c: INTEGER);   (* peste lume, in pixelii ecranului *)
    VAR b: INTEGER;
  BEGIN
    IF n2 < M2 THEN
      b := n2 * 7;
      t2[b] := x0; t2[b + 1] := y0; t2[b + 2] := x1; t2[b + 3] := y1; t2[b + 4] := x2; t2[b + 5] := y2; t2[b + 6] := c;
      INC(n2)
    END
  END Triunghi2D;

  PROCEDURE Dreptunghi2D*(x, y, lat, inalt, c: INTEGER);
  BEGIN
    Triunghi2D(x, y, x + lat, y, x + lat, y + inalt, c);
    Triunghi2D(x, y, x + lat, y + inalt, x, y + inalt, c)
  END Dreptunghi2D;

  PROCEDURE Arata*;   (* antetul, triunghiurile 2D dupa cele 3D, si cadrul pleaca *)
    VAR b, k, n: INTEGER;
  BEGIN
    n := n2; b := 64 + n3 * 10;
    IF b + n * 7 > cap THEN n := (cap - b) DIV 7 END;
    FOR k := 0 TO n * 7 - 1 DO Pune(b + k, t2[k]) END;
    Pune(0, SEMN); Pune(1, 1); Pune(2, n3); Pune(3, n);
    Pune(4, fond); Pune(5, Mii(fov));
    Pune(6, Mii(ox)); Pune(7, Mii(oy)); Pune(8, Mii(oz));
    Pune(9, Mii(tx)); Pune(10, Mii(ty)); Pune(11, Mii(tz));
    Pune(12, Mii(cde)); Pune(13, Mii(cpana)); Pune(14, Mii(amb));
    Ecran.Arata
  END Arata;

BEGIN
  w := 1; h := 1; cap := 1; n3 := 0; n2 := 0; fond := 0;
  ox := 0.0; oy := 0.0; oz := 10.0; tx := 0.0; ty := 0.0; tz := 0.0; fov := 60.0; cde := 0.0; cpana := 0.0; amb := 0.35
END OllGL.
