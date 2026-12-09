MODULE Nora3;  (* NORA 3 (23 Nov 2026, Pixipogo 33): she has the net (Pion's screenshots: Wikipedia, CNN lite).
     The search goes to old-search.marginalia.nu, made for text browsers (the new one asks to wait 2 s, for bots).
     A comma or a dot right after a link sits next to it again ("BUCURESTI, AI" and not "BUCURESTI , AI").
     Window ecran-cubn33.dex (NoraNet2: NORA and Web1 for any program).
   NORA 2 (23 Nov 2026, Pixipogo 32): the search is Marginalia, the Swedish one with its own index
     (Pion: "I'd rather have the Swedish one"; not DuckDuckGo). "w words" searches Wikipedia in Romanian.
     The signs the 5 x 7 font has not: ; -> ,  [ { -> (  ] } -> )  _ -> -  | -> /  & -> +, quotes left out
     (in NORA 1 "it; a" showed as "it  a"). The net comes with the window ecran-cubn32.dex.
   NORA 1 (23 Nov 2026, Pixipogo 31): the browser of the court. Pion: "I want Pixipogo with its own
     browser and that's it. We already have a text browser in Eula, so I know it can be done."
     The name is the old one, Nora-hc (Charon backwards); here she is a fairy of Oberon.
     How a page comes:
       NORA writes net.txt ("ID URL") and net-go; the host (the window) fetches the page over HTTPS, follows the
       redirects, turns its letters into UTF-8 and writes net.html, then net-ok.txt:
         "1 ID CODE FINAL-URL"   the page is in net.html
         "0 ID WHY ..."          it did not come
       A reply with an old ID is thrown away (BACK pressed while a page was coming).
     What NORA does with it, all here in Oberon: reads net.html once, byte by byte, and keeps only what you read:
       headings, paragraphs, lists, links, the alt text of pictures. script, style, nav, footer, aside, form,
       button, svg, iframe go away whole. Letters with accents become their plain letter (the 5 x 7 font has no
       others), entities like &amp; &#351; &#x219; are decoded. Then the words are laid out in rows for this screen.
     Screen: the address bar (tap = keyboard; an address, or words = a search on DuckDuckGo Lite), the page
     (drag = scroll, tap on a link = go there), BACK . HOME . START at the bottom.
     With no host (bare metal) NORA says so; with a window that does not know net-go she waits 30 s and says so.
   Pion & Claude, 23.11.2026 *)

  IMPORT Ecran, Fisier, Ceas, OllGL6, Grafica, Keys1, Gazda4, Desk6;

  CONST
    PM = 400000;   (* letters of the words of one page *)
    NW = 60000;    (* words *)
    NL = 2000;     (* links *)
    LL = 300;      (* letters of an address *)
    NR = 40000;    (* rows *)
    NH = 32;       (* pages behind (BACK) *)
    TOP = 168;     (* where the page starts on the screen *)
    MX = 20;       (* the margin *)
    kText = 0; kHead = 1; kSub = 2; kPara = 5; kLine = 6;   (* kinds of words; 5 and 6 are breaks *)
    idle = 0; asking = 1; arrived = 2;

  VAR
    W, H: INTEGER;
    pool: ARRAY PM OF CHAR; np: INTEGER;
    wS, wL, wK, wA, wX: ARRAY NW OF INTEGER; nw: INTEGER;   (* start in pool, length, kind, link (-1 = none), x *)
    links: ARRAY NL, LL OF CHAR; nl: INTEGER;
    rW0, rW1, rY, rM: ARRAY NR OF INTEGER; nr, totalH: INTEGER;   (* rows: first word, after the last, y, size *)
    url, base, title, want, edit: ARRAY LL OF CHAR;
    hist: ARRAY NH, LL OF CHAR; nh: INTEGER;
    state, reqId, tAsk, tPoll, ecur, scroll, scroll0, x0, y0, hw, tMsg: INTEGER;
    down, moved, editing, kdown: BOOLEAN;
    msg: ARRAY 64 OF CHAR;
    (* the reader of net.html *)
    fh, pushed, curStart, curLen, curKind, curA, inA, head, skipDepth, tpos: INTEGER;
    inTitle, inPre, closing, selfc: BOOLEAN;
    tb: ARRAY 1200 OF CHAR;   (* the tag being read, without < and > *)
    tname, skipName: ARRAY 16 OF CHAR;
    linkc, press, white, gold, panel, red, muted, bgk: INTEGER;

  (* ---------- little helpers ---------- *)

  PROCEDURE Len(VAR s: ARRAY OF CHAR): INTEGER;
    VAR k: INTEGER;
  BEGIN k := 0; WHILE (k < LEN(s)) & (s[k] # 0X) DO INC(k) END
    RETURN k
  END Len;

  PROCEDURE Copy(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copy;

  PROCEDURE Add(VAR s: ARRAY OF CHAR; t: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN k := Len(s); i := 0; WHILE (i < LEN(t)) & (t[i] # 0X) & (k < LEN(s) - 1) DO s[k] := t[i]; INC(k); INC(i) END; s[k] := 0X
  END Add;

  PROCEDURE AddC(VAR s: ARRAY OF CHAR; c: CHAR);
    VAR k: INTEGER;
  BEGIN k := Len(s); IF k < LEN(s) - 1 THEN s[k] := c; s[k + 1] := 0X END
  END AddC;

  PROCEDURE Same(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN
    i := 0; ok := TRUE;
    WHILE ok & (i < LEN(b)) & (b[i] # 0X) DO IF (i >= LEN(a)) OR (a[i] # b[i]) THEN ok := FALSE END; INC(i) END;
    IF ok & (i < LEN(a)) & (a[i] # 0X) THEN ok := FALSE END
    RETURN ok
  END Same;

  PROCEDURE Low(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END
    RETURN c
  END Low;

  PROCEDURE Starts(VAR s: ARRAY OF CHAR; p: ARRAY OF CHAR): BOOLEAN;   (* s starts with p, small or capital letters alike *)
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN
    i := 0; ok := TRUE;
    WHILE ok & (i < LEN(p)) & (p[i] # 0X) DO IF (i >= LEN(s)) OR (Low(s[i]) # p[i]) THEN ok := FALSE END; INC(i) END
    RETURN ok
  END Starts;

  PROCEDURE Find(VAR s: ARRAY OF CHAR; p: ARRAY OF CHAR; from: INTEGER): INTEGER;   (* where p is in s; -1 *)
    VAR i, k, r: INTEGER;
  BEGIN
    r := -1; i := from;
    WHILE (r < 0) & (i < LEN(s)) & (s[i] # 0X) DO
      k := 0; WHILE (k < LEN(p)) & (p[k] # 0X) & (i + k < LEN(s)) & (s[i + k] = p[k]) DO INC(k) END;
      IF (k >= LEN(p)) OR (p[k] = 0X) THEN r := i END;
      INC(i)
    END
    RETURN r
  END Find;

  PROCEDURE Cut(VAR s: ARRAY OF CHAR; at, n: INTEGER);   (* takes n letters out of s at at *)
    VAR i: INTEGER;
  BEGIN
    i := at; WHILE (i + n < LEN(s)) & (s[i + n] # 0X) DO s[i] := s[i + n]; INC(i) END;
    IF i < LEN(s) THEN s[i] := 0X END
  END Cut;

  PROCEDURE Say(s: ARRAY OF CHAR);
  BEGIN Copy(s, msg); tMsg := 110
  END Say;

  PROCEDURE Signal(nm: ARRAY OF CHAR);
    VAR h: INTEGER;
  BEGIN h := Fisier.Creeaza(nm); IF h >= 0 THEN Fisier.Scrie(h, 49); Fisier.Gata(h) END
  END Signal;

  PROCEDURE Put(h: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Fisier.Scrie(h, ORD(s[i]) MOD 256); INC(i) END
  END Put;

  PROCEDURE PutN(h, n: INTEGER);
    VAR d: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN
    k := 0; IF n < 0 THEN n := 0 END;
    REPEAT d[k] := CHR(ORD("0") + n MOD 10); n := n DIV 10; INC(k) UNTIL n = 0;
    WHILE k > 0 DO DEC(k); Fisier.Scrie(h, ORD(d[k])) END
  END PutN;

  (* ---------- the words ---------- *)

  PROCEDURE Reset;
  BEGIN
    np := 0; nw := 0; nl := 0; nr := 0; totalH := 0; title[0] := 0X;
    curLen := 0; inA := -1; head := 0; skipDepth := 0; inTitle := FALSE; inPre := FALSE; pushed := -2
  END Reset;

  PROCEDURE EndWord;
  BEGIN
    IF (curLen > 0) & (nw < NW) THEN wS[nw] := curStart; wL[nw] := curLen; wK[nw] := curKind; wA[nw] := curA; INC(nw) END;
    curLen := 0
  END EndWord;

  PROCEDURE Break(k: INTEGER);   (* the end of a line (kLine) or of a paragraph (kPara); never two in a row *)
  BEGIN
    EndWord;
    IF nw > 0 THEN
      IF wK[nw - 1] >= kPara THEN IF k = kPara THEN wK[nw - 1] := kPara END
      ELSIF nw < NW THEN wS[nw] := 0; wL[nw] := 0; wK[nw] := k; wA[nw] := -1; INC(nw)
      END
    END
  END Break;

  PROCEDURE Emit(c: CHAR);   (* one letter of the page; a space ends the word *)
    VAR k: INTEGER;
  BEGIN
    IF inTitle THEN
      k := Len(title);
      IF (k < LL - 1) & ~((c = " ") & ((k = 0) OR (title[k - 1] = " "))) THEN title[k] := c; title[k + 1] := 0X END
    ELSIF c = " " THEN EndWord
    ELSIF np < PM - 1 THEN
      IF curLen >= 150 THEN EndWord END;
      IF curLen = 0 THEN
        curStart := np; curA := inA;
        IF head = 1 THEN curKind := kHead ELSIF head = 2 THEN curKind := kSub ELSE curKind := kText END
      END;
      pool[np] := c; INC(np); INC(curLen)
    END
  END Emit;

  PROCEDURE EmitS(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Emit(s[i]); INC(i) END
  END EmitS;

  PROCEDURE Map(cp: INTEGER): CHAR;   (* a letter of Unicode -> what the 5 x 7 font can draw; 0X = nothing *)
    VAR c: CHAR;
  BEGIN
    c := 0X;
    IF cp = 59 THEN c := ","   (* the font has no ; [ ] { } _ | & or quotes *)
    ELSIF (cp = 91) OR (cp = 123) THEN c := "(" ELSIF (cp = 93) OR (cp = 125) THEN c := ")"
    ELSIF cp = 95 THEN c := "-" ELSIF cp = 124 THEN c := "/" ELSIF cp = 38 THEN c := "+"
    ELSIF (cp = 34) OR (cp = 39) OR (cp = 96) THEN c := 0X
    ELSIF (cp >= 32) & (cp < 127) THEN c := CHR(cp)
    ELSIF (cp = 9) OR (cp = 10) OR (cp = 13) OR (cp = 0A0H) OR ((cp >= 2000H) & (cp <= 200AH)) OR (cp = 202FH) THEN c := " "
    ELSIF ((cp >= 0C0H) & (cp <= 0C5H)) OR ((cp >= 0E0H) & (cp <= 0E5H)) OR ((cp >= 100H) & (cp <= 105H)) THEN c := "a"
    ELSIF (cp = 0C7H) OR (cp = 0E7H) OR ((cp >= 106H) & (cp <= 10DH)) THEN c := "c"
    ELSIF ((cp >= 0C8H) & (cp <= 0CBH)) OR ((cp >= 0E8H) & (cp <= 0EBH)) OR ((cp >= 112H) & (cp <= 11BH)) THEN c := "e"
    ELSIF ((cp >= 0CCH) & (cp <= 0CFH)) OR ((cp >= 0ECH) & (cp <= 0EFH)) OR ((cp >= 128H) & (cp <= 131H)) THEN c := "i"
    ELSIF (cp = 0D1H) OR (cp = 0F1H) OR ((cp >= 143H) & (cp <= 148H)) THEN c := "n"
    ELSIF ((cp >= 0D2H) & (cp <= 0D6H)) OR ((cp >= 0F2H) & (cp <= 0F6H)) OR (cp = 0D8H) OR (cp = 0F8H) OR ((cp >= 14CH) & (cp <= 151H)) THEN c := "o"
    ELSIF ((cp >= 0D9H) & (cp <= 0DCH)) OR ((cp >= 0F9H) & (cp <= 0FCH)) OR ((cp >= 168H) & (cp <= 173H)) THEN c := "u"
    ELSIF (cp = 0DDH) OR (cp = 0FDH) OR (cp = 0FFH) THEN c := "y"
    ELSIF (cp = 0DFH) OR ((cp >= 15AH) & (cp <= 161H)) OR (cp = 218H) OR (cp = 219H) THEN c := "s"
    ELSIF ((cp >= 162H) & (cp <= 165H)) OR (cp = 21AH) OR (cp = 21BH) THEN c := "t"
    ELSIF (cp >= 179H) & (cp <= 17EH) THEN c := "z"
    ELSIF (cp = 141H) OR (cp = 142H) THEN c := "l"
    ELSIF ((cp >= 2010H) & (cp <= 2015H)) OR (cp = 2212H) OR (cp = 2022H) THEN c := "-"
    ELSIF (cp = 2026H) OR (cp = 0B7H) THEN c := "."
    ELSIF cp = 0D7H THEN c := "x"
    END
    RETURN c
  END Map;

  PROCEDURE PutCp(cp: INTEGER);
    VAR c: CHAR;
  BEGIN
    c := Map(cp);
    IF (cp = 10) & inPre THEN Break(kLine) ELSIF c # 0X THEN Emit(c) END
  END PutCp;

  (* ---------- reading net.html ---------- *)

  PROCEDURE Next(): INTEGER;   (* the next byte; -1 at the end *)
    VAR r: INTEGER;
  BEGIN
    IF pushed # -2 THEN r := pushed; pushed := -2 ELSE r := Fisier.Citeste(fh) END
    RETURN r
  END Next;

  PROCEDURE IsLetter(c: INTEGER): BOOLEAN;
  BEGIN RETURN ((c >= ORD("a")) & (c <= ORD("z"))) OR ((c >= ORD("A")) & (c <= ORD("Z")))
  END IsLetter;

  PROCEDURE IsAlnum(c: INTEGER): BOOLEAN;
  BEGIN RETURN IsLetter(c) OR ((c >= ORD("0")) & (c <= ORD("9")))
  END IsAlnum;

  PROCEDURE ReadUtf(b: INTEGER);   (* a letter that starts with byte b (UTF-8) *)
    VAR n, c, cp: INTEGER;
  BEGIN
    IF b < 80H THEN PutCp(b)
    ELSE
      IF b >= 0F0H THEN n := 3; cp := b MOD 8 ELSIF b >= 0E0H THEN n := 2; cp := b MOD 16
      ELSIF b >= 0C0H THEN n := 1; cp := b MOD 32 ELSE n := 0; cp := -1
      END;
      WHILE n > 0 DO
        c := Next();
        IF (c >= 80H) & (c < 0C0H) THEN cp := cp * 64 + c - 80H; DEC(n) ELSE pushed := c; cp := -1; n := 0 END
      END;
      IF cp >= 0 THEN PutCp(cp) END
    END
  END ReadUtf;

  PROCEDURE Hex(c: CHAR): INTEGER;
    VAR v: INTEGER;
  BEGIN
    v := 0;
    IF (c >= "0") & (c <= "9") THEN v := ORD(c) - ORD("0")
    ELSIF (c >= "a") & (c <= "f") THEN v := ORD(c) - ORD("a") + 10
    ELSIF (c >= "A") & (c <= "F") THEN v := ORD(c) - ORD("A") + 10
    END
    RETURN v
  END Hex;

  PROCEDURE Entity;   (* after & : &amp; &nbsp; &#351; &#x219; ... *)
    VAR e: ARRAY 12 OF CHAR; n, c, cp, i: INTEGER;
  BEGIN
    n := 0; c := Next();
    WHILE (n < 10) & (IsAlnum(c) OR (c = ORD("#"))) DO e[n] := CHR(c); INC(n); c := Next() END;
    e[n] := 0X;
    IF (c = ORD(";")) & (n > 0) THEN
      cp := -1;
      IF e[0] = "#" THEN
        cp := 0;
        IF (e[1] = "x") OR (e[1] = "X") THEN i := 2; WHILE e[i] # 0X DO cp := cp * 16 + Hex(e[i]); INC(i) END
        ELSE i := 1; WHILE (e[i] >= "0") & (e[i] <= "9") DO cp := cp * 10 + ORD(e[i]) - ORD("0"); INC(i) END
        END
      ELSIF Same(e, "amp") THEN cp := 38 ELSIF Same(e, "lt") THEN cp := 60 ELSIF Same(e, "gt") THEN cp := 62
      ELSIF Same(e, "quot") THEN cp := 34 ELSIF Same(e, "apos") THEN cp := 39 ELSIF Same(e, "nbsp") THEN cp := 0A0H
      ELSIF Same(e, "mdash") THEN cp := 2014H ELSIF Same(e, "ndash") THEN cp := 2013H ELSIF Same(e, "hellip") THEN cp := 2026H
      ELSIF Same(e, "laquo") THEN cp := 0ABH ELSIF Same(e, "raquo") THEN cp := 0BBH
      ELSIF Same(e, "lsquo") OR Same(e, "rsquo") THEN cp := 2019H
      ELSIF Same(e, "ldquo") OR Same(e, "rdquo") OR Same(e, "bdquo") THEN cp := 201CH
      ELSIF Same(e, "middot") THEN cp := 0B7H ELSIF Same(e, "bull") THEN cp := 2022H ELSIF Same(e, "times") THEN cp := 0D7H
      END;
      IF cp >= 0 THEN PutCp(cp) END   (* an entity NORA does not know: nothing *)
    ELSE
      Emit("&"); i := 0; WHILE i < n DO Emit(e[i]); INC(i) END; pushed := c
    END
  END Entity;

  PROCEDURE SkipComment;   (* after <! : a comment to -->, or <!DOCTYPE ...> to > *)
    VAR c, dash: INTEGER; done: BOOLEAN;
  BEGIN
    c := Next(); done := FALSE;
    IF c = ORD("-") THEN
      c := Next(); dash := 0;
      WHILE ~done & (c >= 0) DO
        c := Next();
        IF c = ORD("-") THEN INC(dash) ELSIF (c = ORD(">")) & (dash >= 2) THEN done := TRUE ELSE dash := 0 END
      END
    ELSE
      WHILE (c >= 0) & (c # ORD(">")) DO c := Next() END
    END
  END SkipComment;

  PROCEDURE SkipRaw(VAR name: ARRAY OF CHAR);   (* script, style, textarea: everything up to </name *)
    VAR c, k: INTEGER; done: BOOLEAN;
  BEGIN
    done := FALSE; c := Next();
    WHILE ~done & (c >= 0) DO
      IF c = ORD("<") THEN
        c := Next();
        IF c = ORD("/") THEN
          k := 0; c := Next();
          WHILE (k < LEN(name)) & (name[k] # 0X) & (c >= 0) & (Low(CHR(c)) = name[k]) DO INC(k); c := Next() END;
          IF (k >= LEN(name)) OR (name[k] = 0X) THEN
            WHILE (c >= 0) & (c # ORD(">")) DO c := Next() END; done := TRUE
          END
        END
      ELSE c := Next()
      END
    END
  END SkipRaw;

  PROCEDURE ReadTag(c: INTEGER);   (* after <, c is its first letter: the tag into tb, its name into tname *)
    VAR n, q, prev, i, j: INTEGER;
  BEGIN
    n := 0; q := 0; prev := 0;
    WHILE (c >= 0) & ~((c = ORD(">")) & (q = 0)) DO
      IF q # 0 THEN IF c = q THEN q := 0 END
      ELSIF ((c = 22H) OR (c = 27H)) & (prev = ORD("=")) THEN q := c
      END;
      IF (q = 0) & (c > 32) THEN prev := c END;
      IF n < LEN(tb) - 1 THEN tb[n] := CHR(c MOD 256); INC(n) END;
      c := Next()
    END;
    tb[n] := 0X;
    i := 0; closing := tb[0] = "/"; IF closing THEN i := 1 END;
    j := 0;
    WHILE IsAlnum(ORD(tb[i])) & (j < LEN(tname) - 1) DO tname[j] := Low(tb[i]); INC(i); INC(j) END;
    tname[j] := 0X; tpos := i; IF tpos < 1 THEN tpos := 1 END;
    selfc := (n > 0) & (tb[n - 1] = "/")
  END ReadTag;

  PROCEDURE Attr(nm: ARRAY OF CHAR; VAR v: ARRAY OF CHAR);   (* the value of attribute nm of the tag in tb; "" *)
    VAR i, k, j: INTEGER; q: CHAR; found: BOOLEAN;
  BEGIN
    i := tpos; found := FALSE; v[0] := 0X;
    WHILE ~found & (i < LEN(tb)) & (tb[i] # 0X) DO
      IF (tb[i] = 22X) OR (tb[i] = 27X) THEN   (* a value in quotes: jump over it *)
        q := tb[i]; INC(i); WHILE (tb[i] # 0X) & (tb[i] # q) DO INC(i) END; IF tb[i] # 0X THEN INC(i) END
      ELSIF tb[i - 1] <= " " THEN
        k := 0; WHILE (nm[k] # 0X) & (Low(tb[i + k]) = nm[k]) DO INC(k) END;
        IF nm[k] = 0X THEN
          j := i + k; WHILE tb[j] = " " DO INC(j) END;
          IF tb[j] = "=" THEN found := TRUE; i := j + 1 ELSE INC(i) END
        ELSE INC(i)
        END
      ELSE INC(i)
      END
    END;
    IF found THEN
      WHILE tb[i] = " " DO INC(i) END;
      q := " "; IF (tb[i] = 22X) OR (tb[i] = 27X) THEN q := tb[i]; INC(i) END;
      j := 0;
      WHILE (tb[i] # 0X) & (tb[i] # q) & ~((q = " ") & (tb[i] = "/") & (tb[i + 1] = 0X)) & (j < LEN(v) - 1) DO
        IF (tb[i] = "&") & (tb[i + 1] = "a") & (tb[i + 2] = "m") & (tb[i + 3] = "p") & (tb[i + 4] = ";") THEN
          v[j] := "&"; i := i + 5
        ELSE v[j] := tb[i]; INC(i)
        END;
        INC(j)
      END;
      v[j] := 0X
    END
  END Attr;

  (* ---------- addresses ---------- *)

  PROCEDURE Origin(VAR s: ARRAY OF CHAR): INTEGER;   (* where the path starts: after scheme://host *)
    VAR i: INTEGER;
  BEGIN
    i := Find(s, "://", 0);
    IF i < 0 THEN i := 0 ELSE i := i + 3 END;
    WHILE (i < LEN(s)) & (s[i] # 0X) & (s[i] # "/") & (s[i] # "?") & (s[i] # "#") DO INC(i) END
    RETURN i
  END Origin;

  PROCEDURE Dots(VAR s: ARRAY OF CHAR);   (* /./ and /x/../ out of the path *)
    VAR o, p, q: INTEGER; again: BOOLEAN;
  BEGIN
    o := Origin(s); again := TRUE;
    WHILE again DO
      again := FALSE;
      p := Find(s, "/./", o);
      IF p >= 0 THEN Cut(s, p, 2); again := TRUE
      ELSE
        p := Find(s, "/../", o);
        IF p >= 0 THEN
          q := p - 1; WHILE (q > o) & (s[q] # "/") DO DEC(q) END;
          IF (q >= o) & (s[q] = "/") THEN Cut(s, q, p + 3 - q) ELSE Cut(s, p, 3) END;
          again := TRUE
        END
      END
    END
  END Dots;

  PROCEDURE Resolve(VAR h: ARRAY OF CHAR; VAR out: ARRAY OF CHAR);   (* a link of the page -> a whole address; "" = none *)
    VAR t: ARRAY LL OF CHAR; i, o, k: INTEGER;
  BEGIN
    i := 0; WHILE (h[i] = " ") OR (h[i] = 9X) OR (h[i] = 0AX) DO INC(i) END;
    k := 0; WHILE (i < LEN(h)) & (h[i] # 0X) & (k < LL - 1) DO t[k] := h[i]; INC(i); INC(k) END; t[k] := 0X;
    out[0] := 0X;
    IF (t[0] = 0X) OR (t[0] = "#") OR Starts(t, "javascript:") OR Starts(t, "mailto:") OR Starts(t, "tel:") OR Starts(t, "data:") THEN
      (* nothing to open *)
    ELSIF (Find(t, "://", 0) > 0) & (Find(t, "://", 0) < 10) THEN Copy(t, out)
    ELSIF (t[0] = "/") & (t[1] = "/") THEN
      i := Find(base, "://", 0); IF i < 0 THEN Copy("https:", out) ELSE Copy(base, out); out[i + 1] := 0X END;
      Add(out, t)
    ELSE
      Copy(base, out); o := Origin(out);
      IF t[0] = "/" THEN out[o] := 0X
      ELSIF t[0] = "?" THEN
        i := o; WHILE (out[i] # 0X) & (out[i] # "?") & (out[i] # "#") DO INC(i) END; out[i] := 0X
      ELSE
        i := o; WHILE (out[i] # 0X) & (out[i] # "?") & (out[i] # "#") DO INC(i) END; out[i] := 0X;
        k := Len(out) - 1; WHILE (k >= o) & (out[k] # "/") DO DEC(k) END;
        IF k >= o THEN out[k + 1] := 0X ELSE out[o] := 0X; AddC(out, "/") END
      END;
      Add(out, t); Dots(out)
    END;
    i := Find(out, "#", 0); IF i > 0 THEN out[i] := 0X END;
    i := Find(out, "uddg=", 0);   (* a result of DuckDuckGo: go straight to the page it points to *)
    IF i > 0 THEN
      i := i + 5; k := 0;
      WHILE (out[i] # 0X) & (out[i] # "&") & (k < LL - 1) DO
        IF (out[i] = "%") & (out[i + 1] # 0X) & (out[i + 2] # 0X) THEN t[k] := CHR(Hex(out[i + 1]) * 16 + Hex(out[i + 2])); i := i + 3
        ELSE t[k] := out[i]; INC(i)
        END;
        INC(k)
      END;
      t[k] := 0X; IF Find(t, "://", 0) > 0 THEN Copy(t, out) END
    END
  END Resolve;

  PROCEDURE NewLink(u: ARRAY OF CHAR): INTEGER;
    VAR r: INTEGER;
  BEGIN
    r := -1; IF (u[0] # 0X) & (nl < NL) THEN Copy(u, links[nl]); r := nl; INC(nl) END
    RETURN r
  END NewLink;

  (* ---------- what each tag means ---------- *)

  PROCEDURE Tag;
    VAR v, res: ARRAY LL OF CHAR; i: INTEGER;
  BEGIN
    IF skipDepth > 0 THEN   (* inside nav, footer, ...: only the same tag matters *)
      IF Same(tname, skipName) THEN IF closing THEN DEC(skipDepth) ELSIF ~selfc THEN INC(skipDepth) END END
    ELSIF ~closing & (Same(tname, "script") OR Same(tname, "style") OR Same(tname, "textarea")) THEN
      IF ~selfc THEN SkipRaw(tname) END
    ELSIF ~closing & ~selfc & (Same(tname, "nav") OR Same(tname, "footer") OR Same(tname, "aside") OR Same(tname, "form")
        OR Same(tname, "button") OR Same(tname, "svg") OR Same(tname, "iframe") OR Same(tname, "select")
        OR Same(tname, "template") OR Same(tname, "object") OR Same(tname, "canvas") OR Same(tname, "video") OR Same(tname, "audio")) THEN
      Copy(tname, skipName); skipDepth := 1
    ELSIF Same(tname, "title") THEN inTitle := ~closing & ~selfc
    ELSIF Same(tname, "a") THEN
      EndWord; inA := -1;
      IF ~closing THEN Attr("href", v); Resolve(v, res); inA := NewLink(res) END
    ELSIF Same(tname, "br") THEN Break(kLine)
    ELSIF Same(tname, "h1") OR Same(tname, "h2") THEN Break(kPara); IF closing THEN head := 0 ELSE head := 1 END
    ELSIF Same(tname, "h3") OR Same(tname, "h4") OR Same(tname, "h5") OR Same(tname, "h6") THEN
      Break(kPara); IF closing THEN head := 0 ELSE head := 2 END
    ELSIF Same(tname, "li") THEN IF ~closing THEN Break(kLine); Emit("-"); Emit(" ") END
    ELSIF Same(tname, "p") OR Same(tname, "ul") OR Same(tname, "ol") OR Same(tname, "dl") OR Same(tname, "table")
        OR Same(tname, "blockquote") OR Same(tname, "hr") OR Same(tname, "section") OR Same(tname, "article")
        OR Same(tname, "main") OR Same(tname, "center") OR Same(tname, "address") OR Same(tname, "details") THEN
      Break(kPara)
    ELSIF Same(tname, "pre") THEN Break(kPara); inPre := ~closing
    ELSIF Same(tname, "div") OR Same(tname, "tr") OR Same(tname, "dt") OR Same(tname, "dd") OR Same(tname, "header")
        OR Same(tname, "caption") OR Same(tname, "figcaption") OR Same(tname, "summary") OR Same(tname, "figure") THEN
      Break(kLine)
    ELSIF Same(tname, "td") OR Same(tname, "th") THEN Emit(" ")
    ELSIF Same(tname, "img") & ~closing THEN
      Attr("alt", v);
      IF (v[0] # 0X) & (Len(v) <= 60) THEN
        Emit("("); i := 0; WHILE v[i] # 0X DO IF ORD(v[i]) < 128 THEN Emit(v[i]) END; INC(i) END; Emit(")"); Emit(" ")
      END
    ELSIF Same(tname, "base") & ~closing THEN
      Attr("href", v); IF v[0] # 0X THEN Resolve(v, res); IF res[0] # 0X THEN Copy(res, base) END END
    END
  END Tag;

  PROCEDURE Parse;   (* net.html -> the words *)
    VAR c, d: INTEGER;
  BEGIN
    Reset;
    fh := Fisier.Deschide("net.html");
    IF fh >= 0 THEN
      c := Next();
      WHILE c >= 0 DO
        IF c = ORD("<") THEN
          d := Next();
          IF (d = ORD("!")) OR (d = ORD("?")) THEN SkipComment
          ELSIF (d = ORD("/")) OR IsLetter(d) THEN ReadTag(d); Tag
          ELSE IF skipDepth = 0 THEN Emit("<") END; pushed := d
          END
        ELSIF skipDepth > 0 THEN   (* text that goes away *)
        ELSIF c = ORD("&") THEN Entity
        ELSE ReadUtf(c)
        END;
        c := Next()
      END;
      Fisier.Gata(fh); EndWord
    END
  END Parse;

  (* ---------- rows ---------- *)

  PROCEDURE Glue(c: CHAR): BOOLEAN;
  BEGIN RETURN (c = ",") OR (c = ".") OR (c = ":") OR (c = ")") OR (c = "!") OR (c = "?")
  END Glue;

  PROCEDURE Layout;
    VAR i, x, y, m, mm, wpx: INTEGER; open: BOOLEAN;
  BEGIN
    nr := 0; y := 8; x := MX; m := 2; open := FALSE; i := 0;
    WHILE i < nw DO
      IF wK[i] >= kPara THEN
        IF open THEN rW1[nr] := i; y := y + 7 * m + 10; INC(nr); open := FALSE END;
        IF wK[i] = kPara THEN y := y + 14 END
      ELSE
        IF wK[i] = kHead THEN mm := 3 ELSE mm := 2 END;
        wpx := wL[i] * 6 * mm;
        IF open & ((x + wpx > W - MX) OR (mm # m)) THEN rW1[nr] := i; y := y + 7 * m + 10; INC(nr); open := FALSE END;
        IF ~open & (nr < NR) THEN rW0[nr] := i; rY[nr] := y; rM[nr] := mm; m := mm; x := MX; open := TRUE END;
        IF (x > MX) & (wL[i] > 0) & Glue(pool[wS[i]]) THEN x := x - 6 * mm END;   (* , . ; : ) ! ? sit next to the word before *)
        wX[i] := x; x := x + wpx + 6 * mm
      END;
      IF nr >= NR THEN i := nw ELSE INC(i) END
    END;
    IF open & (nr < NR) THEN rW1[nr] := nw; y := y + 7 * m + 10; INC(nr) END;
    totalH := y + 20
  END Layout;

  PROCEDURE Piece(i: INTEGER; VAR s: ARRAY OF CHAR);   (* the letters of word i *)
    VAR k: INTEGER;
  BEGIN
    k := 0; WHILE (k < wL[i]) & (k < LEN(s) - 1) DO s[k] := pool[wS[i] + k]; INC(k) END; s[k] := 0X
  END Piece;

  PROCEDURE WordAt(x, y: INTEGER): INTEGER;   (* the link word under the finger; -1 *)
    VAR r, i, m, yy, res: INTEGER;
  BEGIN
    res := -1; r := 0;
    WHILE (res < 0) & (r < nr) DO
      yy := TOP + scroll + rY[r]; m := rM[r];
      IF (y >= yy - 6) & (y < yy + 7 * m + 8) THEN
        i := rW0[r];
        WHILE (res < 0) & (i < rW1[r]) DO
          IF (wA[i] >= 0) & (x >= wX[i] - 10) & (x < wX[i] + wL[i] * 6 * m + 10) THEN res := i END;
          INC(i)
        END
      END;
      INC(r)
    END
    RETURN res
  END WordAt;

  (* ---------- pages of NORA's own ---------- *)

  PROCEDURE Link(label, u: ARRAY OF CHAR);
  BEGIN EndWord; inA := NewLink(u); EmitS(label); EndWord; inA := -1; Break(kLine)
  END Link;

  PROCEDURE StartPage;
  BEGIN
    Reset; title := "NORA"; base := "nora:start";
    head := 1; EmitS("NORA"); Break(kPara); head := 0;
    EmitS("the browser of the court. The host brings the page, NORA keeps only its words and links, here in Oberon,");
    EmitS(" and the cube draws them."); Break(kPara);
    head := 2; EmitS("Start from here"); Break(kPara); head := 0;
    Link("Wikipedia in Romanian", "https://ro.m.wikipedia.org/");
    Link("Wikipedia in English", "https://en.m.wikipedia.org/");
    Link("NPR news, text only", "https://text.npr.org/");
    Link("CNN lite", "https://lite.cnn.com/");
    Link("Hacker News", "https://news.ycombinator.com/");
    Link("Marginalia, the search of the small web", "https://old-search.marginalia.nu/");
    Break(kPara);
    head := 2; EmitS("How"); Break(kPara); head := 0;
    EmitS("Tap the address bar to write. An address with a dot opens it, a few words are a search on Marginalia,"); EmitS(" and w and a few words a search on Wikipedia."); Break(kLine);
    EmitS("Drag the page to read on, tap a link to go there. BACK takes you to the page before."); Break(kPara);
    EmitS("Pages made only of JavaScript (mail, banks) stay empty here."); EndWord;
    Layout; scroll := 0
  END StartPage;

  PROCEDURE ErrorPage(why: ARRAY OF CHAR);
    VAR u: ARRAY LL OF CHAR;
  BEGIN
    Copy(want, u);
    Reset; title := "NORA"; Copy(u, base);
    head := 1; EmitS("This page did not come"); Break(kPara); head := 0;
    EmitS(u); Break(kPara); EmitS(why); Break(kPara);
    Link("Try again", u); Link("Start page", "nora:start");
    Layout; scroll := 0
  END ErrorPage;

  (* ---------- going somewhere ---------- *)

  PROCEDURE Go(u: ARRAY OF CHAR; push: BOOLEAN);
    VAR h, i: INTEGER; t: ARRAY LL OF CHAR;
  BEGIN
    Copy(u, t);
    IF push & (url[0] # 0X) THEN
      IF nh = NH THEN FOR i := 1 TO NH - 1 DO Copy(hist[i], hist[i - 1]) END; DEC(nh) END;
      Copy(url, hist[nh]); INC(nh)
    END;
    Copy(t, want);
    IF Same(t, "nora:start") THEN StartPage; Copy(t, url); state := idle
    ELSIF ~Gazda4.Hosted() THEN Copy(t, url); ErrorPage("There is no host under Pixipogo, so no net (bare metal)."); state := idle
    ELSE
      INC(reqId); Fisier.Sterge("net-ok.txt");
      h := Fisier.Creeaza("net.txt");
      IF h >= 0 THEN
        PutN(h, reqId); Fisier.Scrie(h, 32); Put(h, t); Fisier.Scrie(h, 10); Fisier.Gata(h);
        Signal("net-go"); state := asking; tAsk := Ceas.Ms(); tPoll := tAsk
      ELSE Copy(t, url); ErrorPage("NORA could not write net.txt."); state := idle
      END
    END
  END Go;

  PROCEDURE Back;
    VAR t: ARRAY LL OF CHAR;
  BEGIN
    IF nh > 0 THEN DEC(nh); Copy(hist[nh], t); Go(t, FALSE) ELSE Say("NOTHING BEHIND") END
  END Back;

  PROCEDURE ReadLine(h: INTEGER; VAR s: ARRAY OF CHAR);
    VAR c, n: INTEGER;
  BEGIN
    n := 0; c := Fisier.Citeste(h);
    WHILE (c >= 0) & (c # 10) DO IF (c >= 32) & (c < 127) & (n < LEN(s) - 1) THEN s[n] := CHR(c); INC(n) END; c := Fisier.Citeste(h) END;
    s[n] := 0X
  END ReadLine;

  PROCEDURE Word(VAR s: ARRAY OF CHAR; k: INTEGER; VAR d: ARRAY OF CHAR);   (* word k of s; with k < 0: from word -k to the end *)
    VAR i, j, w, kk: INTEGER;
  BEGIN
    kk := ABS(k); i := 0; w := 0;
    WHILE (s[i] # 0X) & (w < kk) DO
      WHILE (s[i] # 0X) & (s[i] # " ") DO INC(i) END;
      WHILE s[i] = " " DO INC(i) END;
      INC(w)
    END;
    j := 0;
    WHILE (s[i] # 0X) & ((k < 0) OR (s[i] # " ")) & (j < LEN(d) - 1) DO d[j] := s[i]; INC(i); INC(j) END;
    d[j] := 0X
  END Word;

  PROCEDURE Num(VAR s: ARRAY OF CHAR): INTEGER;
    VAR i, v: INTEGER;
  BEGIN i := 0; v := 0; WHILE (s[i] >= "0") & (s[i] <= "9") DO v := v * 10 + ORD(s[i]) - ORD("0"); INC(i) END
    RETURN v
  END Num;

  PROCEDURE Poll;
    VAR h, now: INTEGER; line: ARRAY 400 OF CHAR; w: ARRAY LL OF CHAR;
  BEGIN
    now := Ceas.Ms();
    IF (state = asking) & (now - tPoll >= 200) THEN
      tPoll := now;
      h := Fisier.Deschide("net-ok.txt");
      IF h >= 0 THEN
        ReadLine(h, line); Fisier.Gata(h); Word(line, 1, w);
        IF Num(w) = reqId THEN
          Fisier.Sterge("net-ok.txt");
          IF line[0] = "1" THEN
            Word(line, 3, w); IF w[0] = 0X THEN Copy(want, w) END;
            Copy(w, base); Copy(w, url); state := arrived
          ELSE Word(line, -2, w); Copy(want, url); ErrorPage(w); state := idle
          END
        END
      ELSIF now - tAsk > 30000 THEN
        Copy(want, url); ErrorPage("No answer from the window. NORA needs the window ecran-cubn33.dex, which brings the net.");
        state := idle
      END
    ELSIF state = arrived THEN   (* the frame before showed LOADING; now the reading *)
      Parse; Layout; scroll := 0; state := idle;
      IF title[0] # 0X THEN Copy(title, w); w[40] := 0X; Say(w) END
    END
  END Poll;

  PROCEDURE Submit;   (* what was written in the address bar *)
    VAR s, u: ARRAY LL OF CHAR; i, j, c: INTEGER; hexd: ARRAY 17 OF CHAR;
  BEGIN
    i := 0; WHILE edit[i] = " " DO INC(i) END;
    j := 0; WHILE (edit[i] # 0X) & (j < LL - 1) DO s[j] := edit[i]; INC(i); INC(j) END; s[j] := 0X;
    WHILE (j > 0) & (s[j - 1] = " ") DO DEC(j); s[j] := 0X END;
    IF s[0] # 0X THEN
      IF Find(s, "://", 0) > 0 THEN Go(s, TRUE)
      ELSIF Same(s, "nora:start") THEN Go(s, TRUE)
      ELSIF (Find(s, ".", 0) > 0) & (Find(s, " ", 0) < 0) THEN u := "https://"; Add(u, s); Go(u, TRUE)
      ELSE
        hexd := "0123456789ABCDEF"; i := 0;
        IF ((s[0] = "w") OR (s[0] = "W")) & (s[1] = " ") THEN u := "https://ro.m.wikipedia.org/w/index.php?search="; i := 2
        ELSE u := "https://old-search.marginalia.nu/search?query="
        END;
        WHILE s[i] # 0X DO
          c := ORD(s[i]) MOD 256;
          IF IsAlnum(c) OR (s[i] = "-") OR (s[i] = "_") OR (s[i] = ".") THEN AddC(u, s[i])
          ELSIF s[i] = " " THEN AddC(u, "+")
          ELSE AddC(u, "%"); AddC(u, hexd[c DIV 16]); AddC(u, hexd[c MOD 16])
          END;
          INC(i)
        END;
        Go(u, TRUE)
      END
    END
  END Submit;

  (* ---------- the screens ---------- *)

  PROCEDURE Short(VAR s: ARRAY OF CHAR; n: INTEGER);
  BEGIN IF (n > 1) & (Len(s) > n) THEN s[n - 1] := "."; s[n] := 0X END
  END Short;

  PROCEDURE Shown(VAR s: ARRAY OF CHAR);   (* the address without https:// and www. *)
    VAR i: INTEGER;
  BEGIN
    IF state = asking THEN Copy(want, s) ELSE Copy(url, s) END;
    IF Same(s, "nora:start") THEN Copy("START PAGE . TAP TO WRITE", s) END;
    i := Find(s, "://", 0); IF (i > 0) & (i < 10) THEN Cut(s, 0, i + 3) END;
    IF Starts(s, "www.") THEN Cut(s, 0, 4) END
  END Shown;

  PROCEDURE Draw;
    VAR r, i, yy, m, c, vh, bh, by: INTEGER; s: ARRAY 160 OF CHAR;
  BEGIN
    OllGL6.Incepe(Desk6.bg);
    r := 0;
    WHILE (r < nr) & (OllGL6.Liber2D() > 3000) DO
      yy := TOP + scroll + rY[r]; m := rM[r];
      IF (yy > TOP - 40) & (yy < H - 84) THEN
        FOR i := rW0[r] TO rW1[r] - 1 DO
          IF wK[i] < kPara THEN
            IF (i = hw) & down & ~moved THEN OllGL6.Rotund2D(wX[i] - 6, yy - 5, wL[i] * 6 * m + 10, 7 * m + 10, 6, press) END;
            Piece(i, s);
            IF wA[i] >= 0 THEN c := linkc ELSIF wK[i] = kSub THEN c := Desk6.Accent() ELSE c := Desk6.text END;
            OllGL6.Text2D(wX[i], yy, s, m, c);
            IF wA[i] >= 0 THEN OllGL6.Dreptunghi2D(wX[i], yy + 7 * m + 2, wL[i] * 6 * m - m, 2, linkc) END
          END
        END
      END;
      INC(r)
    END;
    vh := H - 84 - TOP;   (* how far down you are *)
    IF totalH > vh THEN
      bh := vh * vh DIV totalH; IF bh < 30 THEN bh := 30 END;
      by := TOP + (-scroll) * (vh - bh) DIV (totalH - vh);
      OllGL6.Rotund2D(W - 8, by, 5, bh, 2, Desk6.muted)
    END;
    (* the top: title, address bar *)
    OllGL6.Dreptunghi2D(0, 0, W, TOP - 4, Desk6.bg);
    IF state # idle THEN Desk6.Header("NORA", "LOADING ...") ELSE Desk6.Header("NORA", "THE WEB") END;
    OllGL6.Rotund2D(16, 104, W - 32, 54, 27, Desk6.surface);
    OllGL6.Cerc2D(46, 131, 9, linkc); OllGL6.Cerc2D(46, 131, 5, Desk6.surface);
    Shown(s); Short(s, (W - 100) DIV 12);
    IF state # idle THEN
      OllGL6.Text2D(68, 124, s, 2, Desk6.muted);
      i := Ceas.Ms() DIV 4 MOD (W - 80); OllGL6.Rotund2D(40 + i, 150, 40, 4, 2, Desk6.Accent())
    ELSE OllGL6.Text2D(68, 124, s, 2, Desk6.text)
    END;
    (* the bottom *)
    OllGL6.Dreptunghi2D(0, H - 80, W, 160, Desk6.dark);
    OllGL6.Rotund2D(W DIV 6 - 64, H - 62, 128, 44, 22, panel); Desk6.Centre(W DIV 6, H - 46, "BACK", 2, Desk6.text);
    OllGL6.Rotund2D(W DIV 2 - 64, H - 62, 128, 44, 22, panel); Desk6.Centre(W DIV 2, H - 46, "HOME", 2, Desk6.text);
    OllGL6.Rotund2D(5 * W DIV 6 - 64, H - 62, 128, 44, 22, panel); Desk6.Centre(5 * W DIV 6, H - 46, "START", 2, Desk6.text);
    IF tMsg > 0 THEN
      DEC(tMsg); OllGL6.Rotund2D(40, H - 140, W - 80, 44, 22, panel); Desk6.Centre(W DIV 2, H - 124, msg, 2, Desk6.Accent())
    END;
    OllGL6.Arata
  END Draw;

  PROCEDURE EditFrame(isDown: BOOLEAN; x, y: INTEGER);   (* the address bar with the keyboard (pixels, like the editor) *)
    VAR k, i, cols, st, top: INTEGER; hit: BOOLEAN; s: ARRAY LL OF CHAR;
  BEGIN
    hit := ~isDown & kdown; kdown := isDown;
    Grafica.Dreptunghi(0, 0, W, H, bgk);
    Grafica.Text(24, 54, "NORA . WHERE TO?", 3, white);
    Grafica.Dreptunghi(W - 70, 40, 54, 50, panel); Grafica.Text(W - 52, 56, "X", 3, red);
    Grafica.Dreptunghi(16, 110, W - 32, 60, panel);
    cols := (W - 64) DIV 12; st := 0; IF ecur > cols - 1 THEN st := ecur - cols + 1 END;
    i := 0; WHILE (edit[st + i] # 0X) & (i < cols) DO s[i] := edit[st + i]; INC(i) END; s[i] := 0X;
    Grafica.Text(32, 130, s, 2, white);
    Grafica.Dreptunghi(31 + (ecur - st) * 12, 122, 3, 36, gold);
    Grafica.Text(24, 196, "AN ADDRESS: WIKIPEDIA.ORG", 2, muted);
    Grafica.Text(24, 224, "OR A FEW WORDS: MARGINALIA", 2, muted);
    Grafica.Text(24, 252, "W AND WORDS: WIKIPEDIA", 2, muted);
    top := H - Keys1.Height - 10;
    k := Keys1.Draw(top, isDown, hit, x, y);
    IF hit & (y < 100) & (x >= W - 80) THEN editing := FALSE; down := TRUE; moved := TRUE
    ELSIF k = 13 THEN editing := FALSE; down := TRUE; moved := TRUE; Submit
    ELSIF k = 8 THEN IF ecur > 0 THEN Cut(edit, ecur - 1, 1); DEC(ecur) END
    ELSIF k = Keys1.LEFT THEN IF ecur > 0 THEN DEC(ecur) END
    ELSIF k = Keys1.RIGHT THEN IF ecur < Len(edit) THEN INC(ecur) END
    ELSIF (k >= 32) & (k < 127) & (Len(edit) < LL - 2) THEN
      i := Len(edit); WHILE i >= ecur DO edit[i + 1] := edit[i]; DEC(i) END; edit[ecur] := CHR(k); INC(ecur)
    END;
    Ecran.Arata
  END EditFrame;

  PROCEDURE Frame*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;   (* -1 HOME *)
    VAR r, i, lim: INTEGER; t: ARRAY LL OF CHAR;
  BEGIN
    r := 0;
    IF editing THEN EditFrame(isDown, x, y)
    ELSE
      Poll;
      IF isDown & ~down THEN
        down := TRUE; moved := FALSE; x0 := x; y0 := y; scroll0 := scroll; hw := -1;
        IF (y0 >= TOP) & (y0 < H - 84) THEN hw := WordAt(x0, y0) END
      ELSIF isDown THEN
        IF (ABS(y - y0) > 14) OR (ABS(x - x0) > 14) THEN moved := TRUE END;
        IF moved & (y0 >= TOP) & (y0 < H - 84) THEN scroll := scroll0 + y - y0 END
      ELSIF down THEN
        down := FALSE;
        IF ~moved THEN
          IF y0 >= H - 84 THEN
            IF x0 < W DIV 3 THEN Back ELSIF x0 < 2 * W DIV 3 THEN r := -1 ELSE Go("nora:start", TRUE) END
          ELSIF (y0 >= 100) & (y0 < 162) THEN
            editing := TRUE; kdown := FALSE; Keys1.Reset;
            IF state = asking THEN Copy(want, edit) ELSE Copy(url, edit) END;
            IF Same(edit, "nora:start") THEN edit[0] := 0X END;
            ecur := Len(edit)
          ELSIF y0 >= TOP THEN
            i := WordAt(x0, y0); IF i >= 0 THEN Copy(links[wA[i]], t); Go(t, TRUE) END
          END
        END;
        hw := -1
      END;
      lim := (H - 84 - TOP) - totalH; IF lim > 0 THEN lim := 0 END;
      IF scroll > 0 THEN scroll := 0 ELSIF scroll < lim THEN scroll := lim END;
      Draw
    END
    RETURN r
  END Frame;

  PROCEDURE Enter*;   (* the finger that opened NORA does not press anything *)
  BEGIN down := TRUE; moved := TRUE; IF url[0] = 0X THEN url := "nora:start"; StartPage END
  END Enter;

  PROCEDURE Start*(w, h: INTEGER);
  BEGIN W := w; H := h
  END Start;

BEGIN
  W := 1; H := 1; np := 0; nw := 0; nl := 0; nr := 0; totalH := 0; nh := 0; state := idle; reqId := 0; tMsg := 0;
  url[0] := 0X; base[0] := 0X; title[0] := 0X; want[0] := 0X; edit[0] := 0X; msg[0] := 0X; ecur := 0; scroll := 0; hw := -1;
  down := FALSE; moved := FALSE; editing := FALSE; kdown := FALSE; pushed := -2; inA := -1;
  linkc := OllGL6.RGB(125, 211, 252); press := OllGL6.RGB(56, 32, 92); panel := OllGL6.RGB(52, 22, 86);
  white := OllGL6.RGB(240, 235, 250); gold := OllGL6.RGB(212, 160, 23); red := OllGL6.RGB(239, 68, 68);
  muted := OllGL6.RGB(150, 140, 175); bgk := OllGL6.RGB(14, 4, 28)
END Nora3.
