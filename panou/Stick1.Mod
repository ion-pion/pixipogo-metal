MODULE Stick1;  (* STICK 1 (30 nov 2026): scrie Pixipogo pe stickul USB, din telefon.
     Fereastra: ecran-stick1.dex (ECRAN Z7 + scriere cu subdosare, cererea -6).
     1. ALEGE FISIERELE: din selectorul Android alegi BOOTX64.EFI, BOOTIA32.EFI si nucleul (.elf),
        din ce dosare vrei, de cate ori vrei; aplicatia le pastreaza la ea (stick-*.bin).
     2. SCRIE PE STICK: alegi stickul; se scriu EFI/BOOT/BOOTX64.EFI, EFI/BOOT/BOOTIA32.EFI,
        limine.conf (facut de aplicatie) si CubicumN.elf; fereastra verifica marimea fiecaruia.
     Pion & Claude, 30.11.2026 *)

  IMPORT Ceas, Ecran, Fisier, Grafica;

  CONST N = 3;   (* fisierele alese: 0 BOOTX64.EFI, 1 BOOTIA32.EFI, 2 nucleul *)

  VAR w, h, atingeri, stare, t0: INTEGER;
    are: ARRAY N OF BOOLEAN; marime: ARRAY N OF INTEGER;
    mesaj, mesaj2: ARRAY 64 OF CHAR;
    fond, card, aur, alb, gri, verde, rosu: INTEGER;

  (* ---------- siruri mici ---------- *)

  PROCEDURE Pune(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Pune;

  PROCEDURE Adauga(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN
    i := 0; WHILE (i < LEN(d) - 1) & (d[i] # 0X) DO INC(i) END;
    j := 0; WHILE (j < LEN(s)) & (s[j] # 0X) & (i < LEN(d) - 1) DO d[i] := s[j]; INC(i); INC(j) END; d[i] := 0X
  END Adauga;

  PROCEDURE AdaugaNr(VAR d: ARRAY OF CHAR; n: INTEGER);
    VAR c: ARRAY 12 OF CHAR; k, i: INTEGER; s: ARRAY 2 OF CHAR;
  BEGIN
    k := 0; REPEAT c[k] := CHR(ORD("0") + n MOD 10); n := n DIV 10; INC(k) UNTIL n = 0;
    s[1] := 0X; i := k;
    WHILE i > 0 DO DEC(i); s[0] := c[i]; Adauga(d, s) END
  END AdaugaNr;

  PROCEDURE Mare(c: CHAR): CHAR;
  BEGIN IF (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32) END; RETURN c
  END Mare;

  PROCEDURE Termina(s, coada: ARRAY OF CHAR): BOOLEAN;   (* s se termina cu coada (litere mari = mici)? *)
    VAR a, b: INTEGER; ok: BOOLEAN;
  BEGIN
    a := 0; WHILE (a < LEN(s)) & (s[a] # 0X) DO INC(a) END;
    b := 0; WHILE (b < LEN(coada)) & (coada[b] # 0X) DO INC(b) END;
    ok := a >= b;
    WHILE ok & (b > 0) DO DEC(a); DEC(b); ok := Mare(s[a]) = Mare(coada[b]) END;
    RETURN ok
  END Termina;

  (* ---------- fisiere ---------- *)

  PROCEDURE NumeLocal(k: INTEGER; VAR s: ARRAY OF CHAR);
  BEGIN
    IF k = 0 THEN Pune(s, "stick-bootx64.bin") ELSIF k = 1 THEN Pune(s, "stick-bootia32.bin") ELSE Pune(s, "stick-nucleu.bin") END
  END NumeLocal;

  PROCEDURE Copiaza(din, spre: ARRAY OF CHAR): INTEGER;   (* octet cu octet; cati octeti, -1 daca nu merge *)
    VAR a, b, c, n: INTEGER;
  BEGIN
    n := -1; a := Fisier.Deschide(din);
    IF a >= 0 THEN
      b := Fisier.Creeaza(spre);
      IF b >= 0 THEN
        n := 0; c := Fisier.Citeste(a);
        WHILE c >= 0 DO Fisier.Scrie(b, c); INC(n); c := Fisier.Citeste(a) END;
        Fisier.Gata(b)
      END;
      Fisier.Gata(a)
    END;
    RETURN n
  END Copiaza;

  PROCEDURE ScrieText(nume, s: ARRAY OF CHAR);   (* "\" in s = rand nou *)
    VAR f, i: INTEGER;
  BEGIN
    f := Fisier.Creeaza(nume);
    IF f >= 0 THEN
      i := 0;
      WHILE (i < LEN(s)) & (s[i] # 0X) DO
        IF s[i] = "\" THEN Fisier.Scrie(f, 10) ELSE Fisier.Scrie(f, ORD(s[i])) END; INC(i)
      END;
      Fisier.Gata(f)
    END
  END ScrieText;

  PROCEDURE Exista(nume: ARRAY OF CHAR): BOOLEAN;
    VAR f: INTEGER; ok: BOOLEAN;
  BEGIN f := Fisier.Deschide(nume); ok := f >= 0; IF ok THEN Fisier.Gata(f) END; RETURN ok
  END Exista;

  PROCEDURE CitesteRand(f: INTEGER; VAR s: ARRAY OF CHAR): BOOLEAN;   (* FALSE la sfarsit *)
    VAR c, i: INTEGER;
  BEGIN
    i := 0; c := Fisier.Citeste(f);
    WHILE (c >= 0) & (c # 10) DO IF (c # 13) & (i < LEN(s) - 1) THEN s[i] := CHR(c); INC(i) END; c := Fisier.Citeste(f) END;
    s[i] := 0X;
    RETURN (c >= 0) OR (i > 0)
  END CitesteRand;

  PROCEDURE Raspuns(VAR s: ARRAY OF CHAR): BOOLEAN;   (* a raspuns fereastra? *)
    VAR f: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE; f := Fisier.Deschide("raspuns.txt");
    IF f >= 0 THEN ok := CitesteRand(f, s); Fisier.Gata(f); Fisier.Sterge("raspuns.txt") END;
    RETURN ok
  END Raspuns;

  PROCEDURE Primite;   (* alese.txt: "intrare/NUME" pe rand; le iau la mine dupa nume *)
    VAR f, k, n, gasite: INTEGER; r, loc: ARRAY 128 OF CHAR;
  BEGIN
    gasite := 0; f := Fisier.Deschide("alese.txt");
    IF f >= 0 THEN
      WHILE CitesteRand(f, r) DO
        k := -1;
        IF Termina(r, "BOOTX64.EFI") THEN k := 0
        ELSIF Termina(r, "BOOTIA32.EFI") THEN k := 1
        ELSIF Termina(r, ".elf") THEN k := 2
        END;
        IF k >= 0 THEN
          NumeLocal(k, loc); n := Copiaza(r, loc);
          IF n > 0 THEN are[k] := TRUE; marime[k] := n; INC(gasite) END
        END
      END;
      Fisier.Gata(f)
    END;
    Pune(mesaj, "PRIMITE: "); AdaugaNr(mesaj, gasite);
    IF gasite = 0 THEN Pune(mesaj2, "ALEGE BOOTX64.EFI, BOOTIA32.EFI SI .ELF") ELSE mesaj2[0] := 0X END
  END Primite;

  PROCEDURE PeStick;   (* limine.conf + cerere.txt, apoi cererea -6 catre fereastra *)
  BEGIN
    ScrieText("stick-limine.bin", "# PIXIPOGO PE STICK (LIMINE, UEFI). PION & CLAUDE\timeout: 3\\/Pixipogo 53 Metal\    protocol: multiboot1\    path: boot():/CubicumN.elf\");
    ScrieText("cerere.txt", "stick-bootx64.bin>EFI/BOOT/BOOTX64.EFI\stick-bootia32.bin>EFI/BOOT/BOOTIA32.EFI\stick-limine.bin>limine.conf\stick-nucleu.bin>CubicumN.elf\");
    Fisier.Sterge("raspuns.txt");
    Ecran.Nota(-6, 0, 0);
    stare := 2; t0 := Ceas.Ms(); Pune(mesaj, "ALEGE STICKUL (RADACINA)"); Pune(mesaj2, "APOI: FOLOSESTE DOSARUL / PERMITE")
  END PeStick;

  (* ---------- ecranul ---------- *)

  PROCEDURE Buton(y: INTEGER; s: ARRAY OF CHAR; activ: BOOLEAN);
    VAR c: INTEGER;
  BEGIN
    IF activ THEN c := aur ELSE c := gri END;
    Grafica.Dreptunghi(24, y, w - 48, 70, card);
    Grafica.Dreptunghi(24, y, 8, 70, c);
    Grafica.Text(48, y + 21, s, 4, c)
  END Buton;

  PROCEDURE Rand(y, k: INTEGER; s: ARRAY OF CHAR);
    VAR c: INTEGER; t: ARRAY 40 OF CHAR;
  BEGIN
    IF are[k] THEN c := verde ELSE c := gri END;
    Grafica.Cerc(40, y + 10, 8, c);
    Grafica.Text(60, y, s, 3, alb);
    IF are[k] THEN t[0] := 0X; AdaugaNr(t, marime[k]); Adauga(t, " B"); Grafica.Text(w - 24 - 18 * 9, y, t, 3, gri) END
  END Rand;

  PROCEDURE Deseneaza;
    VAR c: INTEGER;
  BEGIN
    Ecran.Umple(fond);
    Grafica.Text(24, 40, "STICK 1", 6, aur);
    Grafica.Text(24, 100, "PIXIPOGO PE STICK USB", 3, gri);
    Rand(170, 0, "BOOTX64.EFI");
    Rand(210, 1, "BOOTIA32.EFI");
    Rand(250, 2, "NUCLEU (.ELF)");
    Buton(320, "1. ALEGE FISIERE", (stare # 1) & (stare # 2));
    Buton(420, "2. SCRIE PE STICK", (stare # 1) & (stare # 2) & are[0] & are[1] & are[2]);
    IF stare = 4 THEN c := rosu ELSIF stare = 3 THEN c := verde ELSE c := alb END;
    Grafica.Text(24, 530, mesaj, 3, c);
    Grafica.Text(24, 570, mesaj2, 2, gri);
    Ecran.Arata
  END Deseneaza;

  PROCEDURE Atinge(x, y: INTEGER);
  BEGIN
    IF (stare = 0) OR (stare = 3) OR (stare = 4) THEN
      IF (y >= 320) & (y < 390) THEN
        Fisier.Sterge("raspuns.txt"); Ecran.Nota(-2, 1, 0);
        stare := 1; t0 := Ceas.Ms(); Pune(mesaj, "ALEGE FISIERELE"); Pune(mesaj2, "TINE APASAT PE UNUL CA SA ALEGI MAI MULTE")
      ELSIF (y >= 420) & (y < 490) & are[0] & are[1] & are[2] THEN PeStick
      END
    END
  END Atinge;

  PROCEDURE Asculta;   (* stare 1 = astept fisierele, 2 = astept scrierea *)
    VAR r: ARRAY 64 OF CHAR;
  BEGIN
    IF Raspuns(r) THEN
      IF stare = 1 THEN
        IF (r[0] = "O") & (r[1] = "K") THEN Primite ELSE Pune(mesaj, r); mesaj2[0] := 0X END;
        stare := 0
      ELSE
        IF (r[0] = "O") & (r[1] = "K") THEN
          stare := 3; Pune(mesaj, "GATA: "); Adauga(mesaj, r); Adauga(mesaj, " FISIERE");
          Pune(mesaj2, "SCRISE SI VERIFICATE. PORNESTE LAPTOPUL.")
        ELSIF (r[0] = "A") & (r[1] = "N") THEN stare := 0; Pune(mesaj, "ANULAT"); mesaj2[0] := 0X
        ELSE stare := 4; Pune(mesaj, "N-A MERS:"); Pune(mesaj2, r)
        END
      END
    END
  END Asculta;

BEGIN
  IF Ecran.Deschide() THEN
    w := Ecran.Latime(); h := Ecran.Inaltime();
    fond := Grafica.RGB(20, 12, 36); card := Grafica.RGB(40, 26, 66); aur := Grafica.RGB(232, 176, 32);
    alb := Grafica.RGB(240, 236, 250); gri := Grafica.RGB(140, 128, 170); verde := Grafica.RGB(80, 210, 120);
    rosu := Grafica.RGB(240, 80, 80);
    Fisier.Sterge("raspuns.txt");
    are[0] := Exista("stick-bootx64.bin"); are[1] := Exista("stick-bootia32.bin"); are[2] := Exista("stick-nucleu.bin");
    marime[0] := 0; marime[1] := 0; marime[2] := 0;
    stare := 0; Pune(mesaj, "PASUL 1: ALEGE FISIERELE"); mesaj2[0] := 0X;
    atingeri := Ecran.Citeste(3);
    WHILE Ecran.Deschis() DO
      IF Ecran.Citeste(3) # atingeri THEN atingeri := Ecran.Citeste(3); Atinge(Ecran.Citeste(1), Ecran.Citeste(2)) END;
      IF (stare = 1) OR (stare = 2) THEN Asculta END;
      Deseneaza;
      Ceas.Asteapta(100)
    END
  END
END Stick1.
