MODULE Desk1;  (* DESK 1 (19 Nov 2026): the desktop of Cubicum N 14. Pion: "I want Cubicum N to look like a
     professional operating system (even if it is only a game)".
   The status bar (clock, the host, battery), the clock on the home screen, the dock (SYNTH, PLAYER, SHELL, APPS)
   and the APPS drawer with three tabs:
     CUBICUM N  its own programs, the tools (INSTALL = Crisalida, BYZ7) and the programs in the cube (.mod, .z7)
     JAHBALON   Pion's apps on the host (ro.jahbalon...)
     ANDROID    every other app of the host
   The host comes from Gazda1; with no host (bare metal) the last two tabs say so.
   Pion & Claude, 19.11.2026 *)

  IMPORT OllGL5, Gazda1, Fs2;

  CONST
    NI = 300;   (* items in the drawer *)
    kHead = 0; kOwn = 1; kTool = 2; kProg = 3; kHost = 4;   (* kinds of items *)
    BAR* = 40;   (* height of the status bar *)

  VAR
    W, H, tab, nIt, scroll0, x0, y0, sMax, tMsg: INTEGER;
    scroll: ARRAY 3 OF INTEGER;
    down, moved, asked: BOOLEAN;
    itK, itV: ARRAY NI OF INTEGER;   (* kind, value: own program number, host app number, file number *)
    itX, itY: ARRAY NI OF INTEGER;
    chosen: ARRAY 40 OF CHAR;
    msg: ARRAY 60 OF CHAR;
    frames: INTEGER;
    bg*, surface, surface2, edge, text, muted, gold, cyan, green, red, violet, dark: INTEGER;

  (* ---------- little helpers ---------- *)

  PROCEDURE Len(s: ARRAY OF CHAR): INTEGER;
    VAR n: INTEGER;
  BEGIN n := 0; WHILE (n < LEN(s)) & (s[n] # 0X) DO INC(n) END
    RETURN n
  END Len;

  PROCEDURE Copy(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copy;

  PROCEDURE Centre*(cx, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);
  BEGIN OllGL5.Text2D(cx - (Len(s) * 6 * m - m) DIV 2, y, s, m, c)
  END Centre;

  PROCEDURE Right(rx, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);
  BEGIN OllGL5.Text2D(rx - (Len(s) * 6 * m - m), y, s, m, c)
  END Right;

  PROCEDURE Two(n: INTEGER; VAR s: ARRAY OF CHAR; VAR k: INTEGER);   (* n as two digits at s[k] *)
  BEGIN s[k] := CHR(ORD("0") + n DIV 10 MOD 10); s[k + 1] := CHR(ORD("0") + n MOD 10); k := k + 2; s[k] := 0X
  END Two;

  PROCEDURE Add(VAR s: ARRAY OF CHAR; t: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN k := Len(s); i := 0; WHILE (i < LEN(t)) & (t[i] # 0X) & (k < LEN(s) - 1) DO s[k] := t[i]; INC(k); INC(i) END; s[k] := 0X
  END Add;

  PROCEDURE AddN(VAR s: ARRAY OF CHAR; n: INTEGER);
    VAR d: ARRAY 12 OF CHAR; k, j: INTEGER;
  BEGIN
    k := 0; IF n < 0 THEN n := 0 END;
    REPEAT d[k] := CHR(ORD("0") + n MOD 10); n := n DIV 10; INC(k) UNTIL n = 0;
    j := Len(s); WHILE (k > 0) & (j < LEN(s) - 1) DO DEC(k); s[j] := d[k]; INC(j) END; s[j] := 0X
  END AddN;

  PROCEDURE Fit(VAR s: ARRAY OF CHAR; n: INTEGER);   (* at most n letters; a long name ends in a dot *)
    VAR k: INTEGER;
  BEGIN
    IF Len(s) > n THEN
      k := n - 1; WHILE (k > 1) & (s[k - 1] = " ") DO DEC(k) END;
      s[k] := "."; s[k + 1] := 0X
    END
  END Fit;

  PROCEDURE Say*(s: ARRAY OF CHAR);   (* a message at the bottom for a moment *)
  BEGIN Copy(s, msg); tMsg := 90
  END Say;

  PROCEDURE Ends(VAR s: ARRAY OF CHAR; e: ARRAY OF CHAR): BOOLEAN;
    VAR n, m, i: INTEGER; ok: BOOLEAN;
  BEGIN
    n := Len(s); m := Len(e); ok := n > m; i := 0;
    WHILE ok & (i < m) DO IF s[n - m + i] # e[i] THEN ok := FALSE END; INC(i) END
    RETURN ok
  END Ends;

  (* ---------- the status bar ---------- *)

  PROCEDURE Status*;
    VAR s: ARRAY 24 OF CHAR; k, b, fill, c: INTEGER;
  BEGIN
    OllGL5.Dreptunghi2D(0, 0, W, BAR, dark);
    s[0] := 0X; k := 0;
    IF Gazda1.HasClock() THEN Two(Gazda1.Clock(3), s, k); s[k] := ":"; INC(k); Two(Gazda1.Clock(4), s, k) ELSE s := "--:--" END;
    OllGL5.Text2D(16, 13, s, 2, text);
    Gazda1.System(s); Centre(W DIV 2, 16, s, 1, muted);
    b := Gazda1.Battery();
    IF b >= 0 THEN
      c := text; IF b <= 15 THEN c := red ELSIF Gazda1.Charging() THEN c := green END;
      OllGL5.Rotund2D(W - 46, 12, 30, 16, 3, muted); OllGL5.Rotund2D(W - 44, 14, 26, 12, 2, dark);
      OllGL5.Dreptunghi2D(W - 16, 17, 3, 6, muted);
      fill := 24 * b DIV 100; IF fill < 1 THEN fill := 1 END;
      OllGL5.Dreptunghi2D(W - 43, 15, fill, 10, c);
      s[0] := 0X; AddN(s, b); Add(s, "%"); Right(W - 54, 13, s, 2, c)
    END
  END Status;

  (* ---------- icons ---------- *)

  PROCEDURE HostIcon(i, x, y, sz: INTEGER);   (* the host's own icon of app i, 16 x 16 in sz x sz *)
    VAR r, b, i0, c, p: INTEGER;
  BEGIN
    p := sz DIV Gazda1.IC;
    FOR r := 0 TO Gazda1.IC - 1 DO
      b := 0;
      WHILE b < Gazda1.IC DO
        c := Gazda1.Pixel(i, b, r);
        IF c # 0 THEN
          i0 := b; WHILE (b < Gazda1.IC) & (Gazda1.Pixel(i, b, r) = c) DO INC(b) END;
          OllGL5.Dreptunghi2D(x + i0 * p, y + r * p, (b - i0) * p, p, c)
        ELSE INC(b)
        END
      END
    END
  END HostIcon;

  PROCEDURE Glyph(kind, x, y, sz: INTEGER);   (* the drawn icons of Cubicum N: 0 synth 1 player 2 shell 3 apps 4 canvas
                                                  5 install 6 byz7 7 .mod 8 .z7 *)
    VAR k, u, c: INTEGER;
  BEGIN
    u := sz DIV 8;
    IF kind = 0 THEN c := gold ELSIF kind = 1 THEN c := green ELSIF kind = 2 THEN c := dark ELSIF kind = 3 THEN c := violet
    ELSIF kind = 4 THEN c := cyan ELSIF kind = 5 THEN c := OllGL5.RGB(236, 112, 99) ELSIF kind = 6 THEN c := OllGL5.RGB(90, 60, 140)
    ELSIF kind = 7 THEN c := OllGL5.RGB(40, 110, 160) ELSE c := OllGL5.RGB(150, 100, 20)
    END;
    OllGL5.Rotund2D(x, y, sz, sz, sz DIV 4, c);
    IF kind = 2 THEN OllGL5.Inel2D(x + sz DIV 2, y + sz DIV 2, sz DIV 2 - 1, 1, edge) END;
    IF kind = 0 THEN   (* keys *)
      FOR k := 0 TO 4 DO OllGL5.Dreptunghi2D(x + u + k * (6 * u DIV 5), y + 2 * u, 6 * u DIV 5 - 2, 4 * u, text) END;
      FOR k := 0 TO 3 DO IF k # 1 THEN OllGL5.Dreptunghi2D(x + u + k * (6 * u DIV 5) + 6 * u DIV 5 - 4, y + 2 * u, 5, 5 * u DIV 2, dark) END END
    ELSIF kind = 1 THEN OllGL5.Triunghi2D(x + 3 * u, y + 2 * u, x + 3 * u, y + 6 * u, x + 6 * u, y + 4 * u, dark)
    ELSIF kind = 2 THEN OllGL5.Text2D(x + 2 * u, y + 3 * u, ">_", sz DIV 24, green)
    ELSIF kind = 3 THEN
      FOR k := 0 TO 8 DO OllGL5.Cerc2D(x + 2 * u + (k MOD 3) * 2 * u, y + 2 * u + (k DIV 3) * 2 * u, u DIV 2 + 1, text) END
    ELSIF kind = 4 THEN
      OllGL5.Rotund2D(x + 3 * u DIV 2, y + 3 * u DIV 2, 5 * u, 5 * u, u DIV 2, text);
      OllGL5.Cerc2D(x + 3 * u, y + 3 * u, u, red); OllGL5.Dreptunghi2D(x + 4 * u, y + 4 * u, 2 * u, 2 * u, gold)
    ELSIF kind = 5 THEN   (* the chrysalis: an egg in a ring *)
      OllGL5.Inel2D(x + 4 * u, y + 4 * u, 3 * u, u DIV 2 + 1, text); OllGL5.Cerc2D(x + 4 * u, y + 4 * u, 3 * u DIV 2, text)
    ELSIF kind = 6 THEN OllGL5.Text2D(x + u + 2, y + 3 * u, "B7", sz DIV 20, gold)
    ELSIF kind = 7 THEN OllGL5.Text2D(x + u + 2, y + 3 * u, "OB", sz DIV 20, text)
    ELSE OllGL5.Text2D(x + u + 2, y + 3 * u, "Z7", sz DIV 20, text)
    END
  END Glyph;

  (* ---------- home ---------- *)

  PROCEDURE DayName(d: INTEGER; VAR s: ARRAY OF CHAR);
  BEGIN
    IF d = 0 THEN Copy("MONDAY", s) ELSIF d = 1 THEN Copy("TUESDAY", s) ELSIF d = 2 THEN Copy("WEDNESDAY", s) ELSIF d = 3 THEN Copy("THURSDAY", s)
    ELSIF d = 4 THEN Copy("FRIDAY", s) ELSIF d = 5 THEN Copy("SATURDAY", s) ELSE Copy("SUNDAY", s) END
  END DayName;

  PROCEDURE MonthName(m: INTEGER; VAR s: ARRAY OF CHAR);
  BEGIN
    IF m = 1 THEN Copy("JANUARY", s) ELSIF m = 2 THEN Copy("FEBRUARY", s) ELSIF m = 3 THEN Copy("MARCH", s) ELSIF m = 4 THEN Copy("APRIL", s)
    ELSIF m = 5 THEN Copy("MAY", s) ELSIF m = 6 THEN Copy("JUNE", s) ELSIF m = 7 THEN Copy("JULY", s) ELSIF m = 8 THEN Copy("AUGUST", s)
    ELSIF m = 9 THEN Copy("SEPTEMBER", s) ELSIF m = 10 THEN Copy("OCTOBER", s) ELSIF m = 11 THEN Copy("NOVEMBER", s) ELSE Copy("DECEMBER", s) END
  END MonthName;

  PROCEDURE DockX(k: INTEGER): INTEGER;   (* left edge of dock icon k (0..3) *)
  BEGIN RETURN 24 + k * ((W - 48) DIV 4) + ((W - 48) DIV 4 - 72) DIV 2
  END DockX;

  PROCEDURE DockY(): INTEGER;
  BEGIN RETURN H - 150
  END DockY;

  PROCEDURE Home*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;   (* over the cube; 1 SYNTH 2 PLAYER 3 SHELL 4 APPS *)
    VAR s, t: ARRAY 40 OF CHAR; k, r, dy: INTEGER;
  BEGIN
    Gazda1.Poll; INC(frames);
    r := 0; dy := DockY();
    IF isDown & ~down THEN down := TRUE; moved := FALSE; x0 := x; y0 := y
    ELSIF isDown THEN IF (ABS(x - x0) > 14) OR (ABS(y - y0) > 14) THEN moved := TRUE END
    ELSIF down THEN
      down := FALSE;
      IF ~moved & (y0 >= dy - 10) & (y0 < dy + 110) THEN
        FOR k := 0 TO 3 DO IF (x0 >= DockX(k) - 16) & (x0 < DockX(k) + 88) THEN r := k + 1 END END
      END
    END;
    Status;
    s[0] := 0X; k := 0;   (* the clock *)
    IF Gazda1.HasClock() THEN Two(Gazda1.Clock(3), s, k); s[k] := ":"; INC(k); Two(Gazda1.Clock(4), s, k) ELSE s := "CUBICUM" END;
    Centre(W DIV 2, BAR + 34, s, 9, text);
    IF Gazda1.HasClock() THEN
      DayName(Gazda1.Clock(6), s); Add(s, " "); AddN(s, Gazda1.Clock(2)); Add(s, " "); MonthName(Gazda1.Clock(1), t); Add(s, t);
      Centre(W DIV 2, BAR + 112, s, 2, muted)
    ELSE Centre(W DIV 2, BAR + 112, "NO CLOCK: BARE METAL", 2, muted)
    END;
    (* the dock *)
    OllGL5.Rotund2D(14, dy - 18, W - 28, 136, 28, surface);
    FOR k := 0 TO 3 DO
      Glyph(k, DockX(k), dy, 72);
      IF k = 0 THEN s := "SYNTH" ELSIF k = 1 THEN s := "PLAYER" ELSIF k = 2 THEN s := "SHELL" ELSE s := "APPS" END;
      Centre(DockX(k) + 36, dy + 84, s, 2, text)
    END;
    IF down & ~moved & (y0 >= dy - 10) & (y0 < dy + 110) THEN   (* the finger on an icon: it lights up *)
      FOR k := 0 TO 3 DO IF (x0 >= DockX(k) - 16) & (x0 < DockX(k) + 88) THEN OllGL5.Inel2D(DockX(k) + 36, dy + 36, 46, 3, gold) END END
    END;
    IF tMsg > 0 THEN DEC(tMsg); OllGL5.Rotund2D(40, BAR + 140, W - 80, 40, 20, surface2); Centre(W DIV 2, BAR + 154, msg, 2, gold) END
    RETURN r
  END Home;

  PROCEDURE Card*(y, h: INTEGER);   (* a glass card across the screen, for the home information *)
  BEGIN OllGL5.Rotund2D(24, y, W - 48, h, 18, surface)
  END Card;

  (* ---------- the drawer ---------- *)

  PROCEDURE Item(k, v: INTEGER);
  BEGIN IF nIt < NI THEN itK[nIt] := k; itV[nIt] := v; INC(nIt) END
  END Item;

  PROCEDURE Build;   (* the items of the tab *)
    VAR i: INTEGER; nm: ARRAY 40 OF CHAR;
  BEGIN
    nIt := 0;
    IF tab = 0 THEN
      Item(kHead, 0); FOR i := 0 TO 3 DO Item(kOwn, i) END;
      Item(kHead, 1); Item(kTool, 0); Item(kTool, 1);
      Item(kHead, 2);
      FOR i := 0 TO Fs2.Count() - 1 DO
        Fs2.Name(i, nm); IF Ends(nm, ".mod") OR Ends(nm, ".z7") THEN Item(kProg, i) END
      END
    ELSE
      FOR i := 0 TO Gazda1.Count() - 1 DO
        IF Gazda1.Mine(i) = (tab = 1) THEN Item(kHost, i) END
      END
    END
  END Build;

  PROCEDURE Layout(top: INTEGER);   (* places the items: 4 in a row, headings on their own row *)
    VAR i, col, y, cw: INTEGER;
  BEGIN
    cw := (W - 32) DIV 4; col := 0; y := top;
    FOR i := 0 TO nIt - 1 DO
      IF itK[i] = kHead THEN
        IF col > 0 THEN y := y + 128; col := 0 END;
        itX[i] := 24; itY[i] := y; y := y + 44
      ELSE
        itX[i] := 16 + col * cw; itY[i] := y; INC(col);
        IF col = 4 THEN col := 0; y := y + 128 END
      END
    END;
    IF col > 0 THEN y := y + 128 END;
    sMax := y - top
  END Layout;

  PROCEDURE Name(i: INTEGER; VAR s: ARRAY OF CHAR);   (* the label under item i *)
    VAR k, v: INTEGER;
  BEGIN
    k := itK[i]; v := itV[i];
    IF k = kOwn THEN
      IF v = 0 THEN Copy("SYNTH", s) ELSIF v = 1 THEN Copy("PLAYER", s) ELSIF v = 2 THEN Copy("SHELL", s) ELSE Copy("CANVAS", s) END
    ELSIF k = kTool THEN IF v = 0 THEN Copy("INSTALL", s) ELSE Copy("BYZ7", s) END
    ELSIF k = kProg THEN Fs2.Name(v, s); k := Len(s); WHILE (k > 0) & (s[k] # ".") DO DEC(k) END; IF k > 0 THEN s[k] := 0X END
    ELSIF k = kHost THEN Gazda1.Label(v, s)
    ELSE s[0] := 0X
    END;
    Fit(s, 9)
  END Name;

  PROCEDURE Tab(k, x, w: INTEGER; s: ARRAY OF CHAR);
  BEGIN
    IF tab = k THEN OllGL5.Rotund2D(x, 116, w, 40, 20, gold); Centre(x + w DIV 2, 130, s, 2, dark)
    ELSE Centre(x + w DIV 2, 130, s, 2, muted)
    END
  END Tab;

  PROCEDURE Tap(tx, ty: INTEGER): INTEGER;   (* what the finger chose in the drawer *)
    VAR i, r, cw, j: INTEGER; nm: ARRAY 40 OF CHAR;
  BEGIN
    r := 0; cw := (W - 32) DIV 4;
    IF (ty >= 110) & (ty < 162) THEN   (* the tabs *)
      j := (tx - 16) * 3 DIV (W - 32); IF j < 0 THEN j := 0 ELSIF j > 2 THEN j := 2 END;
      tab := j; IF (tab > 0) & ~Gazda1.Loaded() & ~Gazda1.Waiting() & Gazda1.Hosted() THEN Gazda1.Ask END; Build
    ELSIF ty >= H - 76 THEN   (* the bottom bar *)
      IF tx < W DIV 3 THEN
        IF Gazda1.Hosted() THEN Gazda1.Ask; Say("ASKING THE HOST FOR ITS APPS") ELSE Say("NO HOST: BARE METAL") END
      ELSIF tx < 2 * W DIV 3 THEN r := -1
      END
    ELSIF ty >= 170 THEN
      i := 0;
      WHILE i < nIt DO
        IF (itK[i] # kHead) & (tx >= itX[i]) & (tx < itX[i] + cw) & (ty >= itY[i] + scroll[tab]) & (ty < itY[i] + scroll[tab] + 124) THEN
          IF itK[i] = kOwn THEN
            IF itV[i] = 3 THEN r := 5 ELSE r := itV[i] + 1 END
          ELSIF itK[i] = kTool THEN
            IF itV[i] = 0 THEN j := Gazda1.Find("ro.jahbalon.crisalida") ELSE j := Gazda1.Find("ro.jahbalon.byz7") END;
            IF ~Gazda1.Hosted() THEN Say("NEEDS A HOST UNDER CUBICUM N")
            ELSIF j < 0 THEN IF itV[i] = 0 THEN Say("CRISALIDA IS NOT ON THE PHONE") ELSE Say("BYZ7 IS NOT ON THE PHONE") END
            ELSIF Gazda1.Launch(j) THEN IF itV[i] = 0 THEN Say("OPENING CRISALIDA") ELSE Say("OPENING BYZ7") END
            END
          ELSIF itK[i] = kProg THEN
            Fs2.Name(itV[i], nm); j := Len(nm); WHILE (j > 0) & (nm[j] # ".") DO DEC(j) END; IF j > 0 THEN nm[j] := 0X END;
            Copy(nm, chosen); r := 10
          ELSIF itK[i] = kHost THEN
            Gazda1.Label(itV[i], nm); Fit(nm, 20);
            IF Gazda1.Launch(itV[i]) THEN msg := "OPENING "; Add(msg, nm); tMsg := 90 END
          END;
          i := nIt
        END;
        INC(i)
      END
    END
    RETURN r
  END Tap;

  PROCEDURE Drawer*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;
    (* the whole APPS screen; -1 HOME, 1 SYNTH, 2 PLAYER, 3 SHELL, 5 CANVAS, 10 RUN the program in Chosen *)
    VAR r, i, j, cw, yy, lim: INTEGER; s: ARRAY 40 OF CHAR; wasLoaded: BOOLEAN;
  BEGIN
    wasLoaded := Gazda1.Loaded(); Gazda1.Poll; IF Gazda1.Loaded() & ~wasLoaded THEN Build END;
    IF ~asked & Gazda1.Hosted() THEN asked := TRUE; Gazda1.Ask END;
    r := 0; cw := (W - 32) DIV 4;
    Layout(178);
    lim := H - 90 - 178 - sMax; IF lim > 0 THEN lim := 0 END;
    IF isDown & ~down THEN down := TRUE; moved := FALSE; x0 := x; y0 := y; scroll0 := scroll[tab]
    ELSIF isDown THEN
      IF ABS(y - y0) > 14 THEN moved := TRUE END;
      IF moved & (y0 >= 170) & (y0 < H - 76) THEN scroll[tab] := scroll0 + y - y0 END
    ELSIF down THEN down := FALSE; IF ~moved THEN r := Tap(x0, y0) END
    END;
    IF scroll[tab] > 0 THEN scroll[tab] := 0 ELSIF scroll[tab] < lim THEN scroll[tab] := lim END;
    OllGL5.Incepe(bg);
    FOR i := 0 TO nIt - 1 DO   (* the grid, under the header *)
      yy := itY[i] + scroll[tab];
      IF (yy > 120) & (yy < H - 80) THEN
        IF itK[i] = kHead THEN
          IF itV[i] = 0 THEN s := "CUBICUM N" ELSIF itV[i] = 1 THEN s := "TOOLS ON THE HOST" ELSE s := "PROGRAMS IN THE CUBE" END;
          OllGL5.Text2D(itX[i], yy + 14, s, 2, gold); OllGL5.Dreptunghi2D(itX[i], yy + 34, W - 48, 1, edge)
        ELSE
          IF down & ~moved & (x0 >= itX[i]) & (x0 < itX[i] + cw) & (y0 >= yy) & (y0 < yy + 124) THEN
            OllGL5.Rotund2D(itX[i] + 4, yy, cw - 8, 122, 18, surface2)
          END;
          IF itK[i] = kOwn THEN IF itV[i] = 3 THEN Glyph(4, itX[i] + (cw - 64) DIV 2, yy + 10, 64) ELSE Glyph(itV[i], itX[i] + (cw - 64) DIV 2, yy + 10, 64) END
          ELSIF itK[i] = kTool THEN Glyph(5 + itV[i], itX[i] + (cw - 64) DIV 2, yy + 10, 64)
          ELSIF itK[i] = kProg THEN Fs2.Name(itV[i], s); IF Ends(s, ".z7") THEN Glyph(8, itX[i] + (cw - 64) DIV 2, yy + 10, 64) ELSE Glyph(7, itX[i] + (cw - 64) DIV 2, yy + 10, 64) END
          ELSE HostIcon(itV[i], itX[i] + (cw - 64) DIV 2, yy + 10, 64)
          END;
          Name(i, s); Centre(itX[i] + cw DIV 2, yy + 88, s, 2, text)
        END
      END
    END;
    IF (tab > 0) & (nIt = 0) THEN
      IF Gazda1.Bare() THEN Centre(W DIV 2, 260, "NO HOST UNDER CUBICUM N", 2, muted); Centre(W DIV 2, 290, "BARE METAL: ONLY ITS OWN APPS", 2, muted)
      ELSIF Gazda1.Waiting() OR ~Gazda1.Hosted() THEN Centre(W DIV 2, 260, "ASKING THE HOST ...", 2, muted)
      ELSIF Gazda1.Loaded() THEN Centre(W DIV 2, 260, "NOTHING HERE", 2, muted)
      ELSE Centre(W DIV 2, 260, "THIS WINDOW CANNOT LIST APPS", 2, muted); Centre(W DIV 2, 290, "NEEDS ECRAN-GL4.DEX", 2, muted)
      END
    END;
    (* the header, over the grid *)
    OllGL5.Dreptunghi2D(0, 0, W, 170, bg);
    Status;
    OllGL5.Text2D(24, BAR + 26, "APPS", 4, text);
    j := 0; FOR i := 0 TO nIt - 1 DO IF itK[i] # kHead THEN INC(j) END END;
    s[0] := 0X; AddN(s, j); IF tab = 0 THEN Add(s, " HERE") ELSE Add(s, " ON THE HOST") END;
    Right(W - 24, BAR + 36, s, 2, muted);
    OllGL5.Rotund2D(16, 112, W - 32, 48, 24, surface);
    Tab(0, 20, (W - 40) DIV 3, "CUBICUM N"); Tab(1, 20 + (W - 40) DIV 3, (W - 40) DIV 3, "JAHBALON");
    Tab(2, 20 + 2 * ((W - 40) DIV 3), (W - 40) DIV 3, "ANDROID");
    (* the bottom bar *)
    OllGL5.Dreptunghi2D(0, H - 80, W, 160, dark);   (* down past H too: the names of the last row do not show under it *)
    Centre(W DIV 6, H - 46, "REFRESH", 2, muted);
    OllGL5.Rotund2D(W DIV 2 - 70, H - 62, 140, 44, 22, surface2); Centre(W DIV 2, H - 46, "HOME", 2, text);
    IF Gazda1.Waiting() THEN Centre(5 * W DIV 6, H - 46, "...", 2, gold) END;
    IF tMsg > 0 THEN DEC(tMsg); OllGL5.Rotund2D(40, H - 136, W - 80, 44, 22, surface2); Centre(W DIV 2, H - 120, msg, 2, gold) END;
    OllGL5.Arata
    RETURN r
  END Drawer;

  PROCEDURE Chosen*(VAR s: ARRAY OF CHAR);   (* the program the drawer chose (its name without .mod) *)
  BEGIN Copy(chosen, s)
  END Chosen;

  PROCEDURE Enter*;   (* the finger that opened a screen does not press anything in it *)
  BEGIN down := TRUE; moved := TRUE; Build
  END Enter;

  PROCEDURE Start*(w, h: INTEGER);
  BEGIN
    W := w; H := h; Gazda1.Poll; Build
  END Start;

BEGIN
  W := 1; H := 1; tab := 0; nIt := 0; scroll[0] := 0; scroll[1] := 0; scroll[2] := 0; down := FALSE; moved := FALSE; asked := FALSE;
  tMsg := 0; msg[0] := 0X; chosen[0] := 0X; frames := 0; sMax := 0;
  bg := OllGL5.RGB(14, 4, 28); surface := OllGL5.RGB(34, 18, 58); surface2 := OllGL5.RGB(56, 32, 92); edge := OllGL5.RGB(80, 58, 112);
  text := OllGL5.RGB(240, 235, 250); muted := OllGL5.RGB(150, 140, 175); gold := OllGL5.RGB(212, 160, 23);
  cyan := OllGL5.RGB(125, 211, 252); green := OllGL5.RGB(74, 222, 128); red := OllGL5.RGB(239, 68, 68);
  violet := OllGL5.RGB(124, 58, 237); dark := OllGL5.RGB(8, 2, 16)
END Desk1.
