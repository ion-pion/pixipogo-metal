MODULE Usb1;  (* USB 1 (30 nov 2026): controlerul USB xHCI, scris in Oberon cu SYSTEM (OLLX11 + metal9).
     Gaseste controlerul pe PCI, il reseteaza, ii face cozile (comenzi, evenimente), cauta ce e in porturi,
     da o adresa primului dispozitiv si ii citeste descriptorul: producatorul si numele.
     Varianta C a aceluiasi drum a mers in QEMU inainte (xh.c). Pion & Claude, 30.11.2026 *)

  IMPORT Out, Ceas, SYSTEM;

  CONST Mare = 65536;   (* 256 KB de memorie pentru controler (DMA) *)

  VAR mem: ARRAY Mare OF INTEGER;
    bar, op, rt, db, csz, maxp, dcbaa, cmdr, evr, erst, inctx, outctx, ep0r, buf: INTEGER;
    ci, cc, ei, ec, e0i, e0c: INTEGER;   (* pozitiile si bitii de ciclu ai cozilor *)
    evA, evS, evC: INTEGER;   (* ultimul eveniment *)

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
          Text(slot, sc, "producator: "); Text(slot, mps, "produs: ")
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
  Out.String("Usb1: USB din Oberon, pe metal"); Out.Ln;
  Cauta
END Usb1.
