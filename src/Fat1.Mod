MODULE Fat1;  (* FAT 1 (30 nov 2026): ca Disc1, plus FAT32: gaseste partitia, listeaza radacina (cu nume lungi),
     afiseaza limine.conf si scrie un fisier nou, SALUT.TXT, fara sa le atinga pe celelalte.
     Varianta C (xf.c) a mers, iar SALUT.TXT a fost citit corect de alt program FAT.
   DISC 1 (30 nov 2026): ca Usb1, plus stocarea USB: configuratie, canalele bulk, comenzi SCSI
     (Bulk-Only): capacitatea, scrie sectorul 100, il citeste inapoi. Varianta C (xd.c) a mers pe USB 3 si USB 2.
   USB 1 (30 nov 2026): controlerul USB xHCI, scris in Oberon cu SYSTEM (OLLX11 + metal9).
     Gaseste controlerul pe PCI, il reseteaza, ii face cozile (comenzi, evenimente), cauta ce e in porturi,
     da o adresa primului dispozitiv si ii citeste descriptorul: producatorul si numele.
     Varianta C a aceluiasi drum a mers in QEMU inainte (xh.c). Pion & Claude, 30.11.2026 *)

  IMPORT Out, Ceas, SYSTEM;

  CONST Mare = 65536;   (* 256 KB de memorie pentru controler (DMA) *)

  VAR mem: ARRAY Mare OF INTEGER;
    bar, op, rt, db, csz, maxp, dcbaa, cmdr, evr, erst, inctx, outctx, ep0r, buf: INTEGER;
    ci, cc, ei, ec, e0i, e0c: INTEGER;   (* pozitiile si bitii de ciclu ai cozilor *)
    evA, evS, evC: INTEGER;   (* ultimul eveniment *)
    rin, rout, ii, ic, oi, oc, dciIn, dciOut, slotG, tag, cbw, csw, dat: INTEGER;   (* stocarea *)
    part, spc, nf, fsz, root, fat0, data, fsec, fcur, sec, dsec: INTEGER;   (* FAT32 *)
    lfn: ARRAY 256 OF CHAR;

  (* ---------- biti, fara AND/OR ---------- *)

  PROCEDURE Bit(x, k: INTEGER): BOOLEAN;
  BEGIN RETURN ODD(ASR(x, k))
  END Bit;

  PROCEDURE Bits(x, lo, n: INTEGER): INTEGER;   (* n biti de la bitul lo *)
  BEGIN RETURN ASR(x, lo) MOD LSL(1, n)
  END Bits;

  PROCEDURE Si(x, m: INTEGER): INTEGER;   (* x AND m *)
    VAR r, k: INTEGER;
  BEGIN r := 0; FOR k := 0 TO 31 DO IF Bit(x, k) & Bit(m, k) THEN r := r + LSL(1, k) END END; RETURN r
  END Si;

  PROCEDURE Pune1(x, k: INTEGER): INTEGER;   (* bitul k pe 1 *)
  BEGIN IF ~Bit(x, k) THEN x := x + LSL(1, k) END; RETURN x
  END Pune1;

  PROCEDURE Pune0(x, k: INTEGER): INTEGER;   (* bitul k pe 0 *)
  BEGIN IF Bit(x, k) THEN x := x - LSL(1, k) END; RETURN x
  END Pune0;

  PROCEDURE R(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET32(a)
  END R;

  PROCEDURE W(a, v: INTEGER);
  BEGIN SYSTEM.PUT32(a, v)
  END W;

  PROCEDURE Hex(x, cifre: INTEGER);
    VAR d: ARRAY 8 OF CHAR; i, v: INTEGER;
  BEGIN
    FOR i := 7 TO 0 BY -1 DO
      v := x MOD 16; x := ASR(x, 4);
      IF v < 10 THEN d[i] := CHR(ORD("0") + v) ELSE d[i] := CHR(ORD("A") + v - 10) END
    END;
    FOR i := 8 - cifre TO 7 DO Out.Char(d[i]) END
  END Hex;

  (* ---------- PCI ---------- *)

  PROCEDURE Pci(b, s, f, reg: INTEGER): INTEGER;
  BEGIN
    SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg)
    RETURN SYSTEM.IN32(0CFCH)
  END Pci;

  PROCEDURE PciScrie(b, s, f, reg, v: INTEGER);
  BEGIN
    SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg);
    SYSTEM.OUT32(0CFCH, v)
  END PciScrie;

  (* ---------- cozile ---------- *)

  PROCEDURE Trb(ring: INTEGER; VAR i, c: INTEGER; a, b, s, ctl: INTEGER);   (* un TRB in coada; la capat, legatura inapoi *)
    VAR t: INTEGER;
  BEGIN
    t := ring + i * 16; W(t, a); W(t + 4, b); W(t + 8, s); W(t + 12, ctl + c); INC(i);
    IF i = 63 THEN
      t := ring + 63 * 16; W(t, ring); W(t + 4, 0); W(t + 8, 0); W(t + 12, 6 * 1024 + 2 + c);
      i := 0; c := 1 - c
    END
  END Trb;

  PROCEDURE Eveniment(): INTEGER;   (* tipul urmatorului eveniment, -1 daca nu vine nimic in 2 secunde *)
    VAR t, c, tip, t0: INTEGER;
  BEGIN
    tip := -1; t0 := Ceas.Ms();
    WHILE (tip < 0) & (Ceas.Ms() - t0 < 2000) DO
      t := evr + ei * 16; c := R(t + 12);
      IF Bits(c, 0, 1) = ec THEN
        evA := R(t); evS := R(t + 8); evC := c; tip := Bits(c, 10, 6);
        INC(ei); IF ei = 64 THEN ei := 0; ec := 1 - ec END;
        W(rt + 38H, evr + ei * 16 + 8); W(rt + 3CH, 0)
      END
    END
    RETURN tip
  END Eveniment;

  PROCEDURE Comanda(a, b, s, ctl: INTEGER): INTEGER;   (* codul de terminare (1 = bine), -1 fara raspuns *)
    VAR t, r: INTEGER;
  BEGIN
    Trb(cmdr, ci, cc, a, b, s, ctl); W(db, 0);
    REPEAT t := Eveniment() UNTIL (t = 33) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Comanda;

  PROCEDURE Descriptor(slot, val, idx, len: INTEGER): INTEGER;   (* GET_DESCRIPTOR pe EP0, in buf *)
    VAR t, r: INTEGER;
  BEGIN
    Trb(ep0r, e0i, e0c, 80H + 6 * 256 + val * 65536, idx + len * 65536, 8, 2 * 1024 + 64 + 3 * 65536);
    Trb(ep0r, e0i, e0c, buf, 0, len, 3 * 1024 + 65536);
    Trb(ep0r, e0i, e0c, 0, 0, 0, 4 * 1024 + 32);
    W(db + slot * 4, 1);
    REPEAT t := Eveniment() UNTIL (t = 32) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Descriptor;

  PROCEDURE Seteaza(slot, rq, val: INTEGER): INTEGER;   (* cerere de control fara date *)
    VAR t, r: INTEGER;
  BEGIN
    Trb(ep0r, e0i, e0c, rq * 256 + val * 65536, 0, 8, 2 * 1024 + 64);
    Trb(ep0r, e0i, e0c, 0, 0, 0, 4 * 1024 + 32 + 65536);
    W(db + slot * 4, 1);
    REPEAT t := Eveniment() UNTIL (t = 32) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Seteaza;

  PROCEDURE Zero(a, n: INTEGER);   (* n octeti (multiplu de 4) *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE i < n DO W(a + i, 0); i := i + 4 END
  END Zero;

  PROCEDURE Bulk(intrare: BOOLEAN; adr, len: INTEGER): INTEGER;
    VAR t, r: INTEGER;
  BEGIN
    IF intrare THEN Trb(rin, ii, ic, adr, 0, len, 1024 + 32 + 4); W(db + slotG * 4, dciIn)
    ELSE Trb(rout, oi, oc, adr, 0, len, 1024 + 32 + 4); W(db + slotG * 4, dciOut)
    END;
    REPEAT t := Eveniment() UNTIL (t = 32) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Bulk;

  PROCEDURE Scsi(cod, lba, len: INTEGER; intrare: BOOLEAN): INTEGER;   (* datele in dat *)   (* starea din CSW (0 = bine), -1 daca nu merge *)
    VAR r: INTEGER;
  BEGIN
    Zero(cbw, 32); W(cbw, 43425355H); W(cbw + 4, tag); INC(tag); W(cbw + 8, len);
    IF intrare THEN SYSTEM.PUT8(cbw + 12, 80H) END;
    SYSTEM.PUT8(cbw + 14, 10); SYSTEM.PUT8(cbw + 15, cod);
    IF (cod = 28H) OR (cod = 2AH) THEN
      SYSTEM.PUT8(cbw + 17, Bits(lba, 24, 8)); SYSTEM.PUT8(cbw + 18, Bits(lba, 16, 8));
      SYSTEM.PUT8(cbw + 19, Bits(lba, 8, 8)); SYSTEM.PUT8(cbw + 20, Bits(lba, 0, 8)); SYSTEM.PUT8(cbw + 22, 1)
    END;
    r := Bulk(FALSE, cbw, 31);
    IF (r = 1) & (len > 0) THEN r := Bulk(intrare, dat, len) END;
    IF r = 1 THEN r := Bulk(TRUE, csw, 13) END;
    IF (r = 1) & (R(csw) = 53425355H) THEN r := SYSTEM.GET8(csw + 12) ELSE r := -1 END
    RETURN r
  END Scsi;

  PROCEDURE Sector(cod, lba, adr: INTEGER): INTEGER;   (* un sector citit (28H) sau scris (2AH) la adresa adr *)
    VAR d, r: INTEGER;
  BEGIN d := dat; dat := adr; r := Scsi(cod, lba, 512, cod = 28H); dat := d
    RETURN r
  END Sector;

  PROCEDURE L16(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET8(a) + SYSTEM.GET8(a + 1) * 256
  END L16;

  PROCEDURE Lba(c: INTEGER): INTEGER;   (* primul sector al clusterului c *)
  BEGIN RETURN data + (c - 2) * spc
  END Lba;

  PROCEDURE Fat(c: INTEGER): INTEGER;   (* urmatorul cluster din lant *)
    VAR l, r: INTEGER;
  BEGIN
    l := fat0 + c * 4 DIV 512;
    IF l # fcur THEN r := Sector(28H, l, fsec); fcur := l END
    RETURN SYSTEM.GET32(fsec + c * 4 MOD 512) MOD 10000000H
  END Fat;

  PROCEDURE Mic(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; RETURN c
  END Mic;

  PROCEDURE La(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR): BOOLEAN;   (* acelasi nume, fara majuscule *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (a[i] # 0X) & (Mic(a[i]) = Mic(b[i])) DO INC(i) END
    RETURN Mic(a[i]) = Mic(b[i])
  END La;

  PROCEDURE Fisiere;
    VAR r, c, sct, e, x, k, q, o, ch, p, cl, sz, confC, confS, nou, i, n, nume: INTEGER;
      gata, areL, pus: BOOLEAN; sn: ARRAY 13 OF CHAR; t: ARRAY 64 OF CHAR;
  BEGIN
    sec := dat + 1000H; fsec := dat + 2000H; dsec := dat + 3000H; fcur := -1;
    r := Sector(28H, 0, sec);
    IF (SYSTEM.GET8(sec + 82) = ORD("F")) & (SYSTEM.GET8(sec + 83) = ORD("A")) THEN part := 0
    ELSE part := SYSTEM.GET32(sec + 1C6H)
    END;
    r := Sector(28H, part, sec);
    spc := SYSTEM.GET8(sec + 13); nf := SYSTEM.GET8(sec + 16);
    fsz := SYSTEM.GET32(sec + 36); root := SYSTEM.GET32(sec + 44);
    fat0 := part + L16(sec + 14); data := fat0 + nf * fsz;
    Out.String("partitia la "); Out.Int(part, 0); Out.String(": "); Out.Int(spc, 0); Out.String(" sectoare/cluster, FAT de ");
    Out.Int(fsz, 0); Out.String(" sectoare x "); Out.Int(nf, 0); Out.String(", radacina in clusterul "); Out.Int(root, 0); Out.Ln;
    IF (spc = 0) OR (fsz = 0) OR (SYSTEM.GET8(sec + 510) # 55H) THEN Out.String("nu e FAT32"); Out.Ln
    ELSE
      (* radacina, cu nume lungi *)
      confC := 0; confS := 0; areL := FALSE; gata := FALSE; c := root;
      WHILE ~gata & (c >= 2) & (c < 0FFFFFF8H) DO
        sct := 0;
        WHILE ~gata & (sct < spc) DO
          r := Sector(28H, Lba(c) + sct, dsec); e := 0;
          WHILE ~gata & (e < 16) DO
            x := dsec + e * 32;
            IF SYSTEM.GET8(x) = 0 THEN gata := TRUE
            ELSIF SYSTEM.GET8(x) = 0E5H THEN areL := FALSE
            ELSIF SYSTEM.GET8(x + 11) = 0FH THEN   (* bucata de nume lung: 13 litere *)
              k := (SYSTEM.GET8(x) MOD 32 - 1) * 13;
              FOR q := 0 TO 12 DO
                IF q < 5 THEN o := 1 + 2 * q ELSIF q < 11 THEN o := 14 + 2 * (q - 5) ELSE o := 28 + 2 * (q - 11) END;
                ch := L16(x + o);
                IF (k + q < 255) THEN IF (ch = 0FFFFH) OR (ch = 0) THEN lfn[k + q] := 0X ELSE lfn[k + q] := CHR(ch MOD 256) END END
              END;
              IF Bit(SYSTEM.GET8(x), 6) & (k + 13 < 256) THEN lfn[k + 13] := 0X END;
              areL := TRUE
            ELSIF Bit(SYSTEM.GET8(x + 11), 3) THEN areL := FALSE   (* eticheta discului *)
            ELSE
              p := 0; q := 0;
              WHILE (q < 8) & (SYSTEM.GET8(x + q) # 20H) DO sn[p] := CHR(SYSTEM.GET8(x + q)); INC(p); INC(q) END;
              IF SYSTEM.GET8(x + 8) # 20H THEN
                sn[p] := "."; INC(p); q := 8;
                WHILE (q < 11) & (SYSTEM.GET8(x + q) # 20H) DO sn[p] := CHR(SYSTEM.GET8(x + q)); INC(p); INC(q) END
              END;
              sn[p] := 0X;
              cl := L16(x + 20) * 65536 + L16(x + 26); sz := SYSTEM.GET32(x + 28);
              Out.String("  "); IF areL THEN Out.String(lfn) ELSE Out.String(sn) END;
              IF Bit(SYSTEM.GET8(x + 11), 4) THEN Out.Char("/") END;
              Out.String("  "); Out.Int(sz, 0); Out.String(" octeti"); Out.Ln;
              IF (areL & La(lfn, "limine.conf")) OR (~areL & La(sn, "limine.conf")) THEN confC := cl; confS := sz END;
              areL := FALSE
            END;
            INC(e)
          END;
          INC(sct)
        END;
        IF ~gata THEN c := Fat(c) END
      END;
      IF confC # 0 THEN
        Out.String("limine.conf:"); Out.Ln;
        r := Sector(28H, Lba(confC), sec);
        i := 0; WHILE (i < confS) & (i < 512) DO Out.Char(CHR(SYSTEM.GET8(sec + i))); INC(i) END
      END;
      (* SALUT.TXT: cluster liber, in toate FAT-urile, datele, intrarea in radacina *)
      nou := 0; c := 3;
      WHILE (nou = 0) & (c < fsz * 128) DO IF Fat(c) = 0 THEN nou := c END; INC(c) END;
      IF nou = 0 THEN Out.String("stickul e plin"); Out.Ln
      ELSE
        FOR k := 0 TO nf - 1 DO
          q := fat0 + k * fsz + nou * 4 DIV 512;
          r := Sector(28H, q, fsec); SYSTEM.PUT32(fsec + nou * 4 MOD 512, 0FFFFFFFH); r := Sector(2AH, q, fsec)
        END;
        fcur := -1;
        t := "Salut din Pixipogo! Scris in FAT32 de Oberon, pe metal.";
        Zero(sec, 512); n := 0; WHILE t[n] # 0X DO SYSTEM.PUT8(sec + n, ORD(t[n])); INC(n) END;
        SYSTEM.PUT8(sec + n, 13); SYSTEM.PUT8(sec + n + 1, 10); n := n + 2;
        r := Sector(2AH, Lba(nou), sec); Zero(sec, 512);
        FOR k := 1 TO spc - 1 DO r := Sector(2AH, Lba(nou) + k, sec) END;
        pus := FALSE; c := root;
        WHILE ~pus & (c >= 2) & (c < 0FFFFFF8H) DO
          sct := 0;
          WHILE ~pus & (sct < spc) DO
            r := Sector(28H, Lba(c) + sct, dsec); e := 0;
            WHILE ~pus & (e < 16) DO
              x := dsec + e * 32;
              IF (SYSTEM.GET8(x) = 0) OR (SYSTEM.GET8(x) = 0E5H) THEN
                Zero(x, 32); t := "SALUT   TXT";
                FOR q := 0 TO 10 DO SYSTEM.PUT8(x + q, ORD(t[q])) END;
                SYSTEM.PUT8(x + 11, 20H);
                nume := nou DIV 65536; SYSTEM.PUT8(x + 20, nume MOD 256); SYSTEM.PUT8(x + 21, nume DIV 256);
                SYSTEM.PUT8(x + 26, nou MOD 256); SYSTEM.PUT8(x + 27, nou DIV 256 MOD 256);
                SYSTEM.PUT32(x + 28, n);
                r := Sector(2AH, Lba(c) + sct, dsec); pus := TRUE
              END;
              INC(e)
            END;
            INC(sct)
          END;
          IF ~pus THEN c := Fat(c) END
        END;
        Out.String("SALUT.TXT: clusterul "); Out.Int(nou, 0); Out.String(", "); Out.Int(n, 0); Out.String(" octeti, intrare ");
        IF pus THEN Out.String("scrisa") ELSE Out.String("NEGASITA (radacina plina)") END; Out.Ln
      END
    END
  END Fisiere;

  PROCEDURE Mare32(a: INTEGER): INTEGER;   (* numar big-endian *)
  BEGIN RETURN ((SYSTEM.GET8(a) * 256 + SYSTEM.GET8(a + 1)) * 256 + SYSTEM.GET8(a + 2)) * 256 + SYSTEM.GET8(a + 3)
  END Mare32;

  PROCEDURE Stocare(slot, port, viteza: INTEGER);
    VAR tot, i, cfg, ein, eout, mpin, mpout, mx, sc, e, r, n: INTEGER; ok: BOOLEAN; t: ARRAY 40 OF CHAR;
  BEGIN
    slotG := slot;
    r := Descriptor(slot, 200H, 0, 9); tot := SYSTEM.GET8(buf + 2) + SYSTEM.GET8(buf + 3) * 256;
    IF tot > 255 THEN tot := 255 END;
    r := Descriptor(slot, 200H, 0, tot); cfg := SYSTEM.GET8(buf + 5);
    ein := 0; eout := 0; mpin := 0; mpout := 0; ok := FALSE; i := 0;
    WHILE (i < tot) & (SYSTEM.GET8(buf + i) > 0) DO
      IF SYSTEM.GET8(buf + i + 1) = 4 THEN ok := (SYSTEM.GET8(buf + i + 5) = 8) & (SYSTEM.GET8(buf + i + 7) = 50H) END;
      IF ok & (SYSTEM.GET8(buf + i + 1) = 5) & (Bits(SYSTEM.GET8(buf + i + 3), 0, 2) = 2) THEN
        e := SYSTEM.GET8(buf + i + 2);
        IF e >= 80H THEN ein := e MOD 16; mpin := SYSTEM.GET8(buf + i + 4) + SYSTEM.GET8(buf + i + 5) * 256
        ELSE eout := e MOD 16; mpout := SYSTEM.GET8(buf + i + 4) + SYSTEM.GET8(buf + i + 5) * 256
        END
      END;
      i := i + SYSTEM.GET8(buf + i)
    END;
    Out.String("config "); Out.Int(cfg, 0); Out.String(": bulk IN "); Out.Int(ein, 0); Out.String(" ("); Out.Int(mpin, 0);
    Out.String("), bulk OUT "); Out.Int(eout, 0); Out.String(" ("); Out.Int(mpout, 0); Out.String(")"); Out.Ln;
    IF (ein = 0) OR (eout = 0) THEN Out.String("nu e un stick (stocare USB)"); Out.Ln
    ELSE
      r := Seteaza(slot, 9, cfg); Out.String("SET_CONFIGURATION: cod "); Out.Int(r, 0); Out.Ln;
      dciIn := ein * 2 + 1; dciOut := eout * 2; IF dciIn > dciOut THEN mx := dciIn ELSE mx := dciOut END;
      Zero(inctx, 1000H);
      W(inctx + 4, 1 + LSL(1, dciIn) + LSL(1, dciOut));
      sc := inctx + csz; W(sc, mx * LSL(1, 27) + viteza * LSL(1, 20)); W(sc + 4, port * 65536);
      e := inctx + (dciIn + 1) * csz; W(e + 4, 3 * 2 + 6 * 8 + mpin * 65536); W(e + 8, rin + 1); W(e + 16, 512);
      e := inctx + (dciOut + 1) * csz; W(e + 4, 3 * 2 + 2 * 8 + mpout * 65536); W(e + 8, rout + 1); W(e + 16, 512);
      r := Comanda(inctx, 0, 0, 12 * 1024 + slot * LSL(1, 24));
      Out.String("Configure Endpoint: cod "); Out.Int(r, 0); Out.Ln;
      IF r = 1 THEN
        r := Scsi(25H, 0, 8, TRUE);
        Out.String("SCSI 25 (capacitate): stare "); Out.Int(r, 0);
        Out.String(", "); Out.Int(Mare32(dat) + 1, 0); Out.String(" sectoare de "); Out.Int(Mare32(dat + 4), 0); Out.Ln;
        Fisiere
      END
    END
  END Stocare;

  PROCEDURE Text(slot, ix: INTEGER; titlu: ARRAY OF CHAR);   (* descriptor de text (UTF-16), afisat ca ASCII *)
    VAR n, i: INTEGER;
  BEGIN
    IF (ix # 0) & (Descriptor(slot, 300H + ix, 409H, 64) = 1) THEN
      n := SYSTEM.GET8(buf); Out.String(titlu);
      i := 2; WHILE i < n DO Out.Char(CHR(SYSTEM.GET8(buf + i))); i := i + 2 END;
      Out.Ln
    END
  END Text;

  PROCEDURE Porneste(b, s, f: INTEGER): BOOLEAN;
    VAR cl, hcs1, hcs2, hcc, sp, m, i, t0: INTEGER; ok: BOOLEAN;
  BEGIN
    bar := Si(Pci(b, s, f, 10H), -16);
    PciScrie(b, s, f, 4, Pune1(Pune1(Pci(b, s, f, 4), 1), 2));   (* memorie + DMA pornite *)
    cl := Bits(R(bar), 0, 8); op := bar + cl;
    hcs1 := R(bar + 4); hcs2 := R(bar + 8); hcc := R(bar + 10H);
    db := bar + Si(R(bar + 14H), -4); rt := bar + Si(R(bar + 18H), -32);
    maxp := Bits(hcs1, 24, 8); IF Bit(hcc, 2) THEN csz := 64 ELSE csz := 32 END;
    sp := Bits(hcs2, 27, 5) + Bits(hcs2, 21, 5) * 32;
    Out.String("xHCI la "); Hex(bar, 8); Out.String(": "); Out.Int(maxp, 0); Out.String(" porturi, ");
    Out.Int(Bits(hcs1, 0, 8), 0); Out.String(" sloturi, context "); Out.Int(csz, 0);
    Out.String(", scratchpad "); Out.Int(sp, 0); Out.Ln;
    (* oprire si resetare *)
    W(op, Pune0(R(op), 0)); t0 := Ceas.Ms(); WHILE ~Bit(R(op + 4), 0) & (Ceas.Ms() - t0 < 1000) DO END;
    W(op, Pune1(R(op), 1)); t0 := Ceas.Ms(); WHILE Bit(R(op), 1) & (Ceas.Ms() - t0 < 1000) DO END;
    t0 := Ceas.Ms(); WHILE Bit(R(op + 4), 11) & (Ceas.Ms() - t0 < 1000) DO END;
    (* memoria: 4 KB aliniata, sub 4 GB *)
    m := (SYSTEM.ADR(mem[0]) + 4095) DIV 4096 * 4096;
    FOR i := 0 TO Mare - 1025 DO W(m + i * 4, 0) END;
    dcbaa := m; cmdr := m + 1000H; evr := m + 2000H; erst := m + 3000H; inctx := m + 4000H;
    outctx := m + 5000H; ep0r := m + 6000H; buf := m + 7000H;
    rin := m + 9000H; rout := m + 0A000H; cbw := m + 0B000H; csw := m + 0B800H; dat := m + 0C000H;
    ii := 0; ic := 1; oi := 0; oc := 1; tag := 1;
    ok := sp <= 47;
    IF ~ok THEN Out.String("prea multe pagini scratchpad"); Out.Ln
    ELSE
      IF sp > 0 THEN   (* paginile cerute de controler *)
        FOR i := 0 TO sp - 1 DO W(m + 8000H + i * 8, m + 10000H + i * 4096) END;
        W(dcbaa, m + 8000H)
      END;
      W(op + 38H, 1); W(op + 30H, dcbaa); W(op + 34H, 0);
      W(op + 18H, cmdr + 1); W(op + 1CH, 0);
      W(erst, evr); W(erst + 4, 0); W(erst + 8, 64);
      W(rt + 28H, 1); W(rt + 38H, evr); W(rt + 3CH, 0); W(rt + 30H, erst); W(rt + 34H, 0);
      ci := 0; cc := 1; ei := 0; ec := 1; e0i := 0; e0c := 1;
      W(op, Pune1(R(op), 0)); t0 := Ceas.Ms(); WHILE Bit(R(op + 4), 0) & (Ceas.Ms() - t0 < 1000) DO END;
      ok := ~Bit(R(op + 4), 0);
      IF ~ok THEN Out.String("controlerul nu porneste"); Out.Ln END
    END
    RETURN ok
  END Porneste;

  PROCEDURE Dispozitiv(port: INTEGER);
    VAR pa, s, viteza, slot, r, mps, sc, e0, t0: INTEGER;
  BEGIN
    pa := op + 400H + 10H * (port - 1); s := R(pa);
    IF ~Bit(s, 1) THEN   (* port USB 2: resetare, ca sa se activeze *)
      W(pa, Si(s, 0E00C3E0H) + 10H);
      t0 := Ceas.Ms(); WHILE ~Bit(R(pa), 21) & (Ceas.Ms() - t0 < 1000) DO END;
      W(pa, Si(R(pa), 0E00C3E0H) + LSL(1, 21))
    END;
    s := R(pa); viteza := Bits(s, 10, 4);
    Out.String("port "); Out.Int(port, 0); Out.String(" activ: "); Out.Int(Bits(s, 1, 1), 0);
    Out.String(", viteza "); Out.Int(viteza, 0); Out.Ln;
    r := Comanda(0, 0, 0, 9 * 1024); slot := Bits(evC, 24, 8);
    Out.String("Enable Slot: cod "); Out.Int(r, 0); Out.String(", slot "); Out.Int(slot, 0); Out.Ln;
    IF r = 1 THEN
      IF viteza = 4 THEN mps := 512 ELSIF viteza = 3 THEN mps := 64 ELSE mps := 8 END;
      sc := inctx + csz; e0 := inctx + 2 * csz;
      W(inctx + 4, 3); W(sc, LSL(1, 27) + viteza * LSL(1, 20)); W(sc + 4, port * 65536);
      W(e0 + 4, 3 * 2 + 4 * 8 + mps * 65536); W(e0 + 8, ep0r + 1); W(e0 + 12, 0); W(e0 + 16, 8);
      W(dcbaa + slot * 8, outctx);
      r := Comanda(inctx, 0, 0, 11 * 1024 + slot * LSL(1, 24));
      Out.String("Address Device: cod "); Out.Int(r, 0); Out.Ln;
      IF r = 1 THEN
        r := Descriptor(slot, 100H, 0, 18);
        Out.String("descriptor: cod "); Out.Int(r, 0);
        Out.String(", USB "); Hex(SYSTEM.GET8(buf + 3) * 256 + SYSTEM.GET8(buf + 2), 3);
        Out.String(", vendor "); Hex(SYSTEM.GET8(buf + 9) * 256 + SYSTEM.GET8(buf + 8), 4);
        Out.String(", produs "); Hex(SYSTEM.GET8(buf + 11) * 256 + SYSTEM.GET8(buf + 10), 4); Out.Ln;
        IF r = 1 THEN
          mps := SYSTEM.GET8(buf + 15); sc := SYSTEM.GET8(buf + 14);   (* indicii textelor *)
          Text(slot, sc, "producator: "); Text(slot, mps, "produs: ");
          Stocare(slot, port, viteza)
        END
      END
    END
  END Dispozitiv;

  PROCEDURE Cauta;
    VAR b, s, f, id, port, p: INTEGER; gasit: BOOLEAN;
  BEGIN
    gasit := FALSE; b := 0;
    WHILE ~gasit & (b < 8) DO
      s := 0;
      WHILE ~gasit & (s < 32) DO
        f := 0;
        WHILE ~gasit & (f < 8) DO
          id := Pci(b, s, f, 0);
          IF (id MOD 65536 # 0FFFFH) & (Pci(b, s, f, 8) DIV 256 MOD 1000000H = 0C0330H) THEN
            gasit := TRUE;
            IF Porneste(b, s, f) THEN
              Ceas.Asteapta(300);   (* porturile isi gasesc dispozitivele *)
              port := 0;
              FOR p := 1 TO maxp DO
                IF Bit(R(op + 400H + 10H * (p - 1)), 0) THEN
                  Out.String("port "); Out.Int(p, 0); Out.String(": ceva conectat (viteza ");
                  Out.Int(Bits(R(op + 400H + 10H * (p - 1)), 10, 4), 0); Out.String(")"); Out.Ln;
                  IF port = 0 THEN port := p END
                END
              END;
              IF port = 0 THEN Out.String("nimic in porturi"); Out.Ln ELSE Dispozitiv(port) END
            END
          END;
          INC(f)
        END;
        INC(s)
      END;
      INC(b)
    END;
    IF ~gasit THEN Out.String("fara controler USB xHCI"); Out.Ln END
  END Cauta;

BEGIN
  Out.String("Fat1: fisiere pe stick, din Oberon, pe metal"); Out.Ln;
  Cauta
END Fat1.
