MODULE Retea6b;  (* RETEA 6b (8 dec 2026): ca Retea6, cu DHCP rabdator (pana la ~60 s, ca Retea5 in Pixipogo) si cu
     numaratoarea pachetelor primite la fiecare incercare; daca DHCP tot nu merge, Urechea asculta oricum.
   RETEA 6 (8 dec 2026): trusa de retea, primele trei unelte. Pornit de pe stick din meniul Limine, ca Retea2.
     Pleaca de la Retea2 (placa Realtek prin porturi IO pe laptop, e1000 in QEMU; DHCP), apoi:
       1. VECINII: ARP catre toate adresele x.x.x.1-254 (de doua ori) -> cine e in retea: IP, MAC, MAC aleator?
       2. USILE: porturi TCP incercate la router (SYN; raspunsul SYN+ACK = deschis, RST = inchis, nimic = tace)
       3. URECHEA: 30 de secunde de ascultat cablul: primele pachete pe rand, apoi numaratoarea si porturile auzite.
     Pe un switch (routerul de acasa) auzi doar ce e pentru toti (broadcast/multicast) si ce e pentru laptop.
     Folosire doar in reteaua ta. Totul se scrie si in PIXIPOGO/retea6b.txt pe stick.
     Pion & Claude, 8.12.2026 *)

  IMPORT Out, Ceas, Fisier, SYSTEM;

  CONST NR = 32;   (* descriptori pe fiecare sens *)
    MV = 64;   (* vecini tinuti minte *)
    MP = 24;   (* porturi tinute minte la ascultat *)
    SECUNDE = 30;   (* cat asculta urechea *)
    RANDURI = 8;   (* cate pachete se arata pe rand *)

  VAR mem: ARRAY 90000 OF INTEGER;   (* ~350 KB: descriptori, tampoane *)
    m, rxr, txr, rxb, txb, tx, rx, ud, td, q: INTEGER;
    tip, bar, io, rxi, txi, ipid, udpN, udpPort, xid: INTEGER;
    tSt, tL, tR, tSnd, tRcv, tN: INTEGER;   (* TCP: tSt 0 inchis, 1 SYN trimis, 2 legat, 3 FIN primit *)
    mac, gwmac, arpmac, tMac: ARRAY 6 OF INTEGER;
    ip, gw, masca, dns, arpip, tIp: ARRAY 4 OF INTEGER;
    aregw, arpok, tRst: BOOLEAN;
    primite: INTEGER;   (* pachete primite de placa, de la pornire *)
    vn: INTEGER; vip: ARRAY MV OF ARRAY 4 OF INTEGER; vmac: ARRAY MV OF ARRAY 6 OF INTEGER;   (* vecinii *)
    np: INTEGER; pKey, pNr: ARRAY MP OF INTEGER;   (* urechea: porturile auzite *)
    ns: INTEGER; sHi, sLo: ARRAY MV OF INTEGER;   (* urechea: cine a vorbit (MAC) *)

  (* ---------- ce scriem: pe ecran si in fisierul de pe stick ---------- *)

  PROCEDURE C(c: CHAR);
  BEGIN Out.Char(c); Fisier.Octet(ORD(c))
  END C;

  PROCEDURE S(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN Out.String(s); i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Fisier.Octet(ORD(s[i])); INC(i) END
  END S;

  PROCEDURE L;
  BEGIN Out.Ln; Fisier.Octet(10)
  END L;

  PROCEDURE N(x: INTEGER);
    VAR d: ARRAY 12 OF CHAR; i: INTEGER; neg: BOOLEAN;
  BEGIN
    neg := x < 0; IF neg THEN x := -x END; i := 0;
    REPEAT d[i] := CHR(ORD("0") + x MOD 10); x := x DIV 10; INC(i) UNTIL x = 0;
    IF neg THEN C("-") END;
    WHILE i > 0 DO DEC(i); C(d[i]) END
  END N;

  PROCEDURE Hex(x, cifre: INTEGER);
    VAR d: ARRAY 8 OF CHAR; i, v: INTEGER;
  BEGIN
    FOR i := 7 TO 0 BY -1 DO
      v := x MOD 16; x := ASR(x, 4);
      IF v < 10 THEN d[i] := CHR(ORD("0") + v) ELSE d[i] := CHR(ORD("a") + v - 10) END
    END;
    FOR i := 8 - cifre TO 7 DO C(d[i]) END
  END Hex;

  (* ---------- unelte ---------- *)

  PROCEDURE Bit(x, k: INTEGER): BOOLEAN;
  BEGIN RETURN ODD(ASR(x, k))
  END Bit;

  PROCEDURE Si(x, y: INTEGER): INTEGER;   (* x AND y *)
    VAR r, k: INTEGER;
  BEGIN r := 0; FOR k := 0 TO 31 DO IF Bit(x, k) & Bit(y, k) THEN r := r + LSL(1, k) END END; RETURN r
  END Si;

  PROCEDURE Pune1(x, k: INTEGER): INTEGER;
  BEGIN IF ~Bit(x, k) THEN x := x + LSL(1, k) END; RETURN x
  END Pune1;

  PROCEDURE R(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET32(a)
  END R;

  PROCEDURE W(a, v: INTEGER);
  BEGIN SYSTEM.PUT32(a, v)
  END W;

  PROCEDURE G(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET8(a)
  END G;

  PROCEDURE P(a, v: INTEGER);
  BEGIN SYSTEM.PUT8(a, v MOD 256)
  END P;

  PROCEDURE G16(a: INTEGER): INTEGER;   (* 16 biti, octetul mare primul (ca in retea) *)
  BEGIN RETURN G(a) * 256 + G(a + 1)
  END G16;

  PROCEDURE P16(a, v: INTEGER);
  BEGIN P(a, ASR(v, 8)); P(a + 1, v)
  END P16;

  PROCEDURE G32(a: INTEGER): INTEGER;
  BEGIN RETURN LSL(G(a), 24) + LSL(G(a + 1), 16) + LSL(G(a + 2), 8) + G(a + 3)
  END G32;

  PROCEDURE P32(a, v: INTEGER);
  BEGIN P(a, ASR(v, 24)); P(a + 1, ASR(v, 16)); P(a + 2, ASR(v, 8)); P(a + 3, v)
  END P32;

  PROCEDURE Copy(d, s, n: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO SYSTEM.PUT8(d + i, SYSTEM.GET8(s + i)) END
  END Copy;

  PROCEDURE Zero(d, n: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO SYSTEM.PUT8(d + i, 0) END
  END Zero;

  PROCEDURE PuneA(d: INTEGER; s: ARRAY OF INTEGER; n: INTEGER);   (* tablou -> memorie *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO P(d + i, s[i]) END
  END PuneA;

  PROCEDURE IaA(s: INTEGER; VAR d: ARRAY OF INTEGER; n: INTEGER);   (* memorie -> tablou *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO d[i] := G(s + i) END
  END IaA;

  PROCEDURE CopiaA(VAR d: ARRAY OF INTEGER; s: ARRAY OF INTEGER; n: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO d[i] := s[i] END
  END CopiaA;

  PROCEDURE EgalM(a: INTEGER; s: ARRAY OF INTEGER): BOOLEAN;   (* 4 octeti din memorie = adresa IP s? *)
    VAR i: INTEGER; e: BOOLEAN;
  BEGIN e := TRUE; FOR i := 0 TO 3 DO IF G(a + i) # s[i] THEN e := FALSE END END; RETURN e
  END EgalM;

  PROCEDURE EgalA(a, b: ARRAY OF INTEGER): BOOLEAN;
    VAR i: INTEGER; e: BOOLEAN;
  BEGIN e := TRUE; FOR i := 0 TO 3 DO IF a[i] # b[i] THEN e := FALSE END END; RETURN e
  END EgalA;

  PROCEDURE ArataIp(t: ARRAY OF CHAR; a: ARRAY OF INTEGER);
  BEGIN
    S(t); N(a[0]); C("."); N(a[1]); C("."); N(a[2]); C("."); N(a[3])
  END ArataIp;

  PROCEDURE IpM(a: INTEGER);   (* adresa IP din memorie *)
  BEGIN N(G(a)); C("."); N(G(a + 1)); C("."); N(G(a + 2)); C("."); N(G(a + 3))
  END IpM;

  PROCEDURE MacA(a: ARRAY OF INTEGER);
    VAR k: INTEGER;
  BEGIN FOR k := 0 TO 5 DO Hex(a[k], 2); IF k < 5 THEN C(":") END END
  END MacA;

  PROCEDURE MacM(a: INTEGER);   (* MAC din memorie *)
    VAR k: INTEGER;
  BEGIN FOR k := 0 TO 5 DO Hex(G(a + k), 2); IF k < 5 THEN C(":") END END
  END MacM;

  PROCEDURE Min(a, b: INTEGER): INTEGER;
  BEGIN IF b < a THEN a := b END; RETURN a
  END Min;

  PROCEDURE NumePort(p: INTEGER);   (* ce e de obicei pe portul p *)
  BEGIN
    IF p = 21 THEN S(" FTP") ELSIF p = 22 THEN S(" SSH") ELSIF p = 23 THEN S(" Telnet")
    ELSIF p = 53 THEN S(" DNS") ELSIF (p = 67) OR (p = 68) THEN S(" DHCP")
    ELSIF p = 80 THEN S(" HTTP") ELSIF p = 123 THEN S(" NTP")
    ELSIF (p = 137) OR (p = 138) OR (p = 139) THEN S(" NetBIOS") ELSIF p = 443 THEN S(" HTTPS") ELSIF p = 445 THEN S(" SMB")
    ELSIF p = 1900 THEN S(" SSDP") ELSIF p = 3702 THEN S(" WS-Discovery") ELSIF p = 5353 THEN S(" mDNS")
    ELSIF p = 5355 THEN S(" LLMNR") ELSIF p = 7547 THEN S(" TR-069") ELSIF p = 8080 THEN S(" HTTP-alt") ELSIF p = 8443 THEN S(" HTTPS-alt")
    END
  END NumePort;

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

  (* ---------- Intel e1000 (QEMU) ---------- *)

  PROCEDURE EInit;
    VAR i, d, lo, hi, t0: INTEGER;
  BEGIN
    W(bar, Pune1(R(bar), 26)); Ceas.Asteapta(10);
    t0 := Ceas.Ms(); WHILE Bit(R(bar), 26) & (Ceas.Ms() - t0 < 500) DO i := i END;
    W(bar, Pune1(Pune1(R(bar), 6), 5));   (* SLU, ASDE *)
    lo := R(bar + 5400H); hi := R(bar + 5404H);
    FOR i := 0 TO 3 DO mac[i] := ASR(lo, 8 * i) MOD 256 END; mac[4] := hi MOD 256; mac[5] := ASR(hi, 8) MOD 256;
    FOR i := 0 TO 127 DO W(bar + 5200H + i * 4, 0) END;
    FOR i := 0 TO NR - 1 DO d := rxr + i * 16; W(d, rxb + i * 2048); W(d + 4, 0); W(d + 8, 0); W(d + 12, 0) END;
    W(bar + 2800H, rxr); W(bar + 2804H, 0); W(bar + 2808H, NR * 16); W(bar + 2810H, 0); W(bar + 2818H, NR - 1);
    W(bar + 100H, 2 + 8000H + 4000000H);   (* EN, BAM, SECRC, 2048 *)
    FOR i := 0 TO NR - 1 DO d := txr + i * 16; W(d, txb + i * 2048); W(d + 4, 0); W(d + 8, 0); W(d + 12, 1) END;
    W(bar + 3800H, txr); W(bar + 3804H, 0); W(bar + 3808H, NR * 16); W(bar + 3810H, 0); W(bar + 3818H, 0);
    W(bar + 410H, 10 + 10 * 1024 + 10 * 100000H);
    W(bar + 400H, 2 + 8 + 15 * 16 + 64 * 4096);
    rxi := 0; txi := 0
  END EInit;

  PROCEDURE ETrimite(n: INTEGER);
    VAR d, i: INTEGER;
  BEGIN
    d := txr + txi * 16; Copy(txb + txi * 2048, tx, n);
    W(d + 8, n + 0B000000H); W(d + 12, 0); txi := (txi + 1) MOD NR; W(bar + 3818H, txi);
    i := 0; WHILE (i < 100000) & ~Bit(R(d + 12), 0) DO INC(i) END
  END ETrimite;

  PROCEDURE EPrimeste(): INTEGER;
    VAR d, n: INTEGER;
  BEGIN
    d := rxr + rxi * 16; n := 0;
    IF Bit(R(d + 12), 0) THEN
      n := R(d + 8) MOD 10000H; IF n > 1600 THEN n := 1600 END; Copy(rx, rxb + rxi * 2048, n);
      W(d + 12, 0); W(bar + 2818H, rxi); rxi := (rxi + 1) MOD NR
    END;
    RETURN n
  END EPrimeste;

  (* ---------- Realtek 8101/8168/8169 (laptopul), prin porturi IO ---------- *)

  PROCEDURE RCap(i: INTEGER): INTEGER;   (* primul cuvant al descriptorului: al placii, ultimul, 2047 octeti *)
    VAR v: INTEGER;
  BEGIN v := LSL(1, 31) + 2047; IF i = NR - 1 THEN v := v + LSL(1, 30) END; RETURN v
  END RCap;

  PROCEDURE RInit;
    VAR i, d, t0: INTEGER;
  BEGIN
    SYSTEM.OUT8(io + 37H, 10H); t0 := Ceas.Ms();
    WHILE Bit(SYSTEM.IN8(io + 37H), 4) & (Ceas.Ms() - t0 < 500) DO i := i END;
    FOR i := 0 TO 5 DO mac[i] := SYSTEM.IN8(io + i) END;
    SYSTEM.OUT8(io + 50H, 0C0H);   (* deblocare configuratie *)
    SYSTEM.OUT16(io + 0E0H, Pune1(Pune1(SYSTEM.IN16(io + 0E0H), 3), 5));   (* C+: PCI multiple RW, RxChkSum *)
    SYSTEM.OUT16(io + 0DAH, 1536);
    SYSTEM.OUT8(io + 0ECH, 3BH);
    FOR i := 0 TO NR - 1 DO d := rxr + i * 16; W(d, RCap(i)); W(d + 4, 0); W(d + 8, rxb + i * 2048); W(d + 12, 0) END;
    FOR i := 0 TO NR - 1 DO d := txr + i * 16; IF i = NR - 1 THEN W(d, LSL(1, 30)) ELSE W(d, 0) END; W(d + 4, 0); W(d + 8, txb + i * 2048); W(d + 12, 0) END;
    SYSTEM.OUT32(io + 20H, txr); SYSTEM.OUT32(io + 24H, 0); SYSTEM.OUT32(io + 0E4H, rxr); SYSTEM.OUT32(io + 0E8H, 0);
    SYSTEM.OUT8(io + 37H, 0CH);   (* RE, TE *)
    SYSTEM.OUT32(io + 40H, 3000000H + 700H);   (* TxConfig *)
    SYSTEM.OUT32(io + 44H, 0E000H + 700H + 0FH);   (* RxConfig: toate pachetele (AAP), al nostru, multicast, broadcast *)
    SYSTEM.OUT32(io + 8, -1); SYSTEM.OUT32(io + 0CH, -1);
    SYSTEM.OUT16(io + 3CH, 0); SYSTEM.OUT16(io + 3EH, 0FFFFH);   (* fara intreruperi *)
    SYSTEM.OUT8(io + 50H, 0);
    rxi := 0; txi := 0
  END RInit;

  PROCEDURE RTrimite(n: INTEGER);
    VAR d, v, i: INTEGER;
  BEGIN
    IF n < 60 THEN Zero(tx + n, 60 - n); n := 60 END;
    d := txr + txi * 16; Copy(txb + txi * 2048, tx, n);
    v := LSL(1, 31) + LSL(1, 29) + LSL(1, 28) + n; IF txi = NR - 1 THEN v := v + LSL(1, 30) END;
    W(d, v); txi := (txi + 1) MOD NR;
    SYSTEM.OUT8(io + 38H, 40H);
    i := 0; WHILE (i < 100000) & Bit(R(d), 31) DO INC(i) END
  END RTrimite;

  PROCEDURE RPrimeste(): INTEGER;
    VAR d, o, n: INTEGER;
  BEGIN
    d := rxr + rxi * 16; o := R(d); n := 0;
    IF ~Bit(o, 31) THEN
      n := o MOD 4000H - 4; IF n < 0 THEN n := 0 END; IF n > 1600 THEN n := 1600 END;
      Copy(rx, rxb + rxi * 2048, n);
      W(d, RCap(rxi)); rxi := (rxi + 1) MOD NR
    END;
    RETURN n
  END RPrimeste;

  PROCEDURE Trimite(n: INTEGER);
  BEGIN IF tip = 1 THEN ETrimite(n) ELSE RTrimite(n) END
  END Trimite;

  PROCEDURE Primeste(): INTEGER;
    VAR n: INTEGER;
  BEGIN IF tip = 1 THEN n := EPrimeste() ELSE n := RPrimeste() END; RETURN n
  END Primeste;

  PROCEDURE Legat(): BOOLEAN;   (* cablul are legatura? *)
    VAR b: BOOLEAN;
  BEGIN IF tip = 1 THEN b := Bit(R(bar + 8), 1) ELSE b := Bit(SYSTEM.IN8(io + 6CH), 1) END; RETURN b
  END Legat;

  (* ---------- Ethernet, IPv4 ---------- *)

  PROCEDURE Suma(a, n, s: INTEGER): INTEGER;   (* suma de control a internetului *)
    VAR i: INTEGER;
  BEGIN
    i := 0; WHILE i + 1 < n DO s := s + G16(a + i); i := i + 2 END;
    IF ODD(n) THEN s := s + G(a + n - 1) * 256 END;
    WHILE s >= 10000H DO s := s MOD 10000H + s DIV 10000H END;
    RETURN 65535 - s
  END Suma;

  PROCEDURE Eth(dm: ARRAY OF INTEGER; typ: INTEGER): INTEGER;
  BEGIN PuneA(tx, dm, 6); PuneA(tx + 6, mac, 6); P16(tx + 12, typ); RETURN 14
  END Eth;

  PROCEDURE Ipv4(dst: ARRAY OF INTEGER; pr, len: INTEGER);   (* antetul IP la tx+14; len = datele de dupa el *)
    VAR h: INTEGER;
  BEGIN
    h := tx + 14; P(h, 45H); P(h + 1, 0); P16(h + 2, 20 + len); P16(h + 4, ipid); INC(ipid);
    P(h + 6, 40H); P(h + 7, 0); P(h + 8, 64); P(h + 9, pr); P16(h + 10, 0);
    PuneA(h + 12, ip, 4); PuneA(h + 16, dst, 4); P16(h + 10, Suma(h, 20, 0))
  END Ipv4;

  PROCEDURE Local(a: ARRAY OF INTEGER): BOOLEAN;
    VAR i: INTEGER; e: BOOLEAN;
  BEGIN e := TRUE; FOR i := 0 TO 3 DO IF Si(a[i], masca[i]) # Si(ip[i], masca[i]) THEN e := FALSE END END; RETURN e
  END Local;

  PROCEDURE ArpCere(t: ARRAY OF INTEGER);
    VAR b: ARRAY 6 OF INTEGER; i, a: INTEGER;
  BEGIN
    FOR i := 0 TO 5 DO b[i] := 255 END;
    a := tx + Eth(b, 806H);
    P16(a, 1); P16(a + 2, 800H); P(a + 4, 6); P(a + 5, 4); P16(a + 6, 1);
    PuneA(a + 8, mac, 6); PuneA(a + 14, ip, 4); Zero(a + 18, 6); PuneA(a + 24, t, 4);
    Trimite(42)
  END ArpCere;

  PROCEDURE TcpTrimite(fl, d, n: INTEGER);   (* catre tIp/tMac; d = adresa datelor *)
    VAR t, hl, s, o: INTEGER;
  BEGIN
    o := Eth(tMac, 800H); IF Bit(fl, 1) THEN hl := 24 ELSE hl := 20 END;
    Ipv4(tIp, 6, hl + n); t := tx + 34;
    P16(t, tL); P16(t + 2, tR); P32(t + 4, tSnd); P32(t + 8, tRcv);
    P(t + 12, hl DIV 4 * 16); P(t + 13, fl); P16(t + 14, 2000H); P16(t + 16, 0); P16(t + 18, 0);
    IF hl = 24 THEN P(t + 20, 2); P(t + 21, 4); P16(t + 22, 1460) END;
    IF n > 0 THEN Copy(t + hl, d, n) END;
    s := ip[0] * 256 + ip[1] + ip[2] * 256 + ip[3] + tIp[0] * 256 + tIp[1] + tIp[2] * 256 + tIp[3] + 6 + hl + n;
    P16(t + 16, Suma(t, hl + n, s));
    Trimite(o + 20 + hl + n)
  END TcpTrimite;

  PROCEDURE Noteaza(am, ai: INTEGER);   (* un vecin vazut in ARP: MAC la am, IP la ai *)
    VAR i: INTEGER; e: BOOLEAN; t: ARRAY 4 OF INTEGER;
  BEGIN
    IaA(ai, t, 4);
    IF (ip[0] # 0) & (t[0] # 0) & Local(t) & ~EgalA(t, ip) THEN
      i := 0; e := FALSE;
      WHILE ~e & (i < vn) DO IF EgalA(vip[i], t) THEN e := TRUE END; INC(i) END;
      IF ~e & (vn < MV) THEN CopiaA(vip[vn], t, 4); IaA(am, vmac[vn], 6); INC(vn) END
    END
  END Noteaza;

  PROCEDURE Pachet(): INTEGER;   (* primeste si trateaza un pachet; lungimea lui, 0 = nimic *)
    VAR n, a, op, h, hl, tot, pr, p, pl, sq, fl, dh, dn, k, o: INTEGER;
      sm: ARRAY 6 OF INTEGER; si: ARRAY 4 OF INTEGER;
  BEGIN
    n := Primeste();
    IF n > 0 THEN
      INC(primite);
      IF G16(rx + 12) = 806H THEN   (* ARP *)
        a := rx + 14; op := G16(a + 6);
        IF (op = 1) OR (op = 2) THEN Noteaza(a + 8, a + 14) END;   (* oricine vorbeste ARP e un vecin *)
        IF (op = 2) & EgalM(a + 14, arpip) THEN IaA(a + 8, arpmac, 6); arpok := TRUE END;
        IF (op = 1) & (ip[0] # 0) & EgalM(a + 24, ip) THEN   (* cine are adresa noastra? noi *)
          IaA(a + 8, sm, 6); IaA(a + 14, si, 4);
          a := tx + Eth(sm, 806H);
          P16(a, 1); P16(a + 2, 800H); P(a + 4, 6); P(a + 5, 4); P16(a + 6, 2);
          PuneA(a + 8, mac, 6); PuneA(a + 14, ip, 4); PuneA(a + 18, sm, 6); PuneA(a + 24, si, 4);
          Trimite(42)
        END
      ELSIF G16(rx + 12) = 800H THEN   (* IPv4 *)
        h := rx + 14; hl := G(h) MOD 16 * 4; tot := G16(h + 2); pr := G(h + 9); p := h + hl; pl := tot - hl;
        IF pr = 1 THEN   (* ICMP *)
          IF (G(p) = 8) & (ip[0] # 0) & EgalM(h + 16, ip) & (pl > 0) & (pl < 1400) THEN   (* raspundem la ping *)
            IaA(h + 12, si, 4); IaA(rx + 6, sm, 6);
            o := Eth(sm, 800H); Ipv4(si, 1, pl); Copy(tx + 34, p, pl);
            P(tx + 34, 0); P16(tx + 36, 0); P16(tx + 36, Suma(tx + 34, pl, 0)); Trimite(34 + pl)
          END
        ELSIF pr = 17 THEN   (* UDP *)
          IF G16(p + 2) = udpPort THEN
            udpN := pl - 8; IF udpN > 1500 THEN udpN := 1500 END; IF udpN < 0 THEN udpN := 0 END;
            Copy(ud, p + 8, udpN)
          END
        ELSIF (pr = 6) & (tSt # 0) & EgalM(h + 12, tIp) THEN   (* TCP *)
          IF (G16(p) = tR) & (G16(p + 2) = tL) THEN
            sq := G32(p + 4); fl := G(p + 13); dh := G(p + 12) DIV 16 * 4; dn := pl - dh;
            IF Bit(fl, 2) THEN tSt := 0; tRst := TRUE   (* RST: usa e inchisa *)
            ELSIF tSt = 1 THEN
              IF Bit(fl, 1) & Bit(fl, 4) THEN tRcv := sq + 1; tSnd := tSnd + 1; tSt := 2 END
            ELSE
              IF (dn > 0) & (sq = tRcv) THEN
                k := dn; IF tN + k > 65536 THEN k := 65536 - tN END;
                Copy(td + tN, p + dh, k); tN := tN + k; tRcv := tRcv + dn
              END;
              IF Bit(fl, 0) & (sq + dn = tRcv) THEN tRcv := tRcv + 1; tSt := 3 END
            END
          END
        END
      END
    END;
    RETURN n
  END Pachet;

  PROCEDURE MacPentru(dst: ARRAY OF INTEGER; VAR mm: ARRAY OF INTEGER): BOOLEAN;   (* ARP pentru dst sau pentru router *)
    VAR t: ARRAY 4 OF INTEGER; k, t0, n: INTEGER; ok: BOOLEAN;
  BEGIN
    IF Local(dst) THEN CopiaA(t, dst, 4) ELSE CopiaA(t, gw, 4) END;
    IF aregw & EgalA(t, gw) THEN CopiaA(mm, gwmac, 6); ok := TRUE
    ELSE
      CopiaA(arpip, t, 4); arpok := FALSE; k := 0;
      WHILE (k < 3) & ~arpok DO
        ArpCere(t); t0 := Ceas.Ms();
        WHILE ~arpok & (Ceas.Ms() - t0 < 1000) DO n := Pachet() END;
        INC(k)
      END;
      IF arpok THEN
        CopiaA(mm, arpmac, 6);
        IF EgalA(t, gw) THEN CopiaA(gwmac, arpmac, 6); aregw := TRUE END
      END;
      ok := arpok
    END;
    RETURN ok
  END MacPentru;

  PROCEDURE UdpTrimite(dst, dm: ARRAY OF INTEGER; sp, dp, d, n: INTEGER);
    VAR o, u: INTEGER;
  BEGIN
    o := Eth(dm, 800H); Ipv4(dst, 17, 8 + n); u := tx + 34;
    P16(u, sp); P16(u + 2, dp); P16(u + 4, 8 + n); P16(u + 6, 0); Copy(u + 8, d, n);
    Trimite(42 + n)
  END UdpTrimite;

  (* ---------- DHCP: adresa de la router ---------- *)

  PROCEDURE DhcpTrimite(tipm: INTEGER; cerut: BOOLEAN; yi, srv: ARRAY OF INTEGER);
    VAR k, i: INTEGER; b, sv: ARRAY 6 OF INTEGER; bc: ARRAY 4 OF INTEGER;
  BEGIN
    Zero(q, 300); P(q, 1); P(q + 1, 1); P(q + 2, 6); P32(q + 4, xid); P(q + 10, 80H); PuneA(q + 28, mac, 6);
    P32(q + 236, 63825363H);
    k := 240; P(q + k, 53); P(q + k + 1, 1); P(q + k + 2, tipm); k := k + 3;
    IF cerut THEN
      P(q + k, 50); P(q + k + 1, 4); PuneA(q + k + 2, yi, 4); k := k + 6;
      P(q + k, 54); P(q + k + 1, 4); PuneA(q + k + 2, srv, 4); k := k + 6
    END;
    P(q + k, 55); P(q + k + 1, 3); P(q + k + 2, 1); P(q + k + 3, 3); P(q + k + 4, 6); P(q + k + 5, 255);
    FOR i := 0 TO 5 DO b[i] := 255 END; FOR i := 0 TO 3 DO bc[i] := 255; sv[i] := ip[i]; ip[i] := 0 END;
    UdpTrimite(bc, b, 68, 67, q, 300);
    FOR i := 0 TO 3 DO ip[i] := sv[i] END
  END DhcpTrimite;

  PROCEDURE DhcpRaspuns(VAR yi, srv: ARRAY OF INTEGER): INTEGER;   (* 2 = oferta, 5 = acceptat, 0 = nimic *)
    VAR t0, n, k, o, l, tm: INTEGER; gata: BOOLEAN;
  BEGIN
    udpPort := 68; udpN := 0; tm := 0; gata := FALSE; t0 := Ceas.Ms();
    WHILE ~gata & (Ceas.Ms() - t0 < 3000) DO
      n := Pachet();
      IF udpN > 240 THEN
        IF G32(ud + 4) # xid THEN udpN := 0
        ELSE
          IaA(ud + 16, yi, 4); k := 240;
          WHILE (k < udpN) & (G(ud + k) # 255) DO
            o := G(ud + k);
            IF o = 0 THEN INC(k)
            ELSE
              l := G(ud + k + 1);
              IF o = 53 THEN tm := G(ud + k + 2)
              ELSIF o = 54 THEN IaA(ud + k + 2, srv, 4)
              ELSIF o = 3 THEN IaA(ud + k + 2, gw, 4)
              ELSIF o = 6 THEN IaA(ud + k + 2, dns, 4)
              ELSIF o = 1 THEN IaA(ud + k + 2, masca, 4)
              END;
              k := k + 2 + l
            END
          END;
          gata := TRUE
        END
      END
    END;
    RETURN tm
  END DhcpRaspuns;

  PROCEDURE Dhcp(): BOOLEAN;
    VAR yi, srv: ARRAY 4 OF INTEGER; k: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE; k := 0; S("DHCP (incercarea: pachete primite):");
    WHILE ~ok & (k < 16) DO
      C(" "); N(k + 1); C(":"); N(primite); IF k MOD 8 = 7 THEN L END;
      DhcpTrimite(1, FALSE, yi, srv);
      IF DhcpRaspuns(yi, srv) = 2 THEN
        DhcpTrimite(3, TRUE, yi, srv);
        IF DhcpRaspuns(yi, srv) = 5 THEN CopiaA(ip, yi, 4); ok := TRUE END
      END;
      INC(k)
    END;
    L;
    RETURN ok
  END Dhcp;

  (* ---------- 1. VECINII ---------- *)

  PROCEDURE Vecinii;
    VAR t: ARRAY 4 OF INTEGER; h, i, k, t0, n, trecere, nr: INTEGER;
  BEGIN
    S("--- 1. Vecinii: cine e in reteaua ta ---"); L;
    IF (masca[0] # 255) OR (masca[1] # 255) OR (masca[2] # 255) THEN
      S("  (reteaua e mai mare de /24: caut doar "); N(ip[0]); C("."); N(ip[1]); C("."); N(ip[2]); S(".1-254)"); L
    END;
    CopiaA(t, ip, 4);
    FOR i := 0 TO 3 DO arpip[i] := 0 END;
    FOR trecere := 1 TO 2 DO   (* de doua ori: unele dispozitive dorm si raspund a doua oara *)
      FOR h := 1 TO 254 DO
        IF h # ip[3] THEN
          t[3] := h; ArpCere(t);
          k := 0; WHILE (k < 8) & (Pachet() > 0) DO INC(k) END;
          Ceas.Asteapta(2)
        END
      END;
      t0 := Ceas.Ms(); WHILE Ceas.Ms() - t0 < 1500 DO n := Pachet() END
    END;
    S("  "); ArataIp("", ip); S("  "); MacA(mac); S("  eu (laptopul)"); L;
    nr := 0;
    FOR h := 0 TO 255 DO
      FOR i := 0 TO vn - 1 DO
        IF vip[i][3] = h THEN
          S("  "); ArataIp("", vip[i]); S("  "); MacA(vmac[i]);
          IF EgalA(vip[i], gw) THEN S("  routerul") END;
          IF Bit(vmac[i][0], 1) THEN S("  MAC aleator (telefon/tableta?)") END;
          L; INC(nr)
        END
      END
    END;
    S("  vecini gasiti: "); N(nr); L
  END Vecinii;

  (* ---------- 2. USILE routerului ---------- *)

  PROCEDURE Usa(port: INTEGER): INTEGER;   (* 1 deschis, 0 inchis, -1 tace *)
    VAR t0, n, r: INTEGER;
  BEGIN
    tR := port; INC(tL); tSnd := Ceas.Ms() * 7919; tRcv := 0; tN := 0; tRst := FALSE; tSt := 1;
    TcpTrimite(2, 0, 0); t0 := Ceas.Ms();
    WHILE (tSt = 1) & (Ceas.Ms() - t0 < 700) DO n := Pachet() END;
    IF tSt = 2 THEN r := 1; TcpTrimite(14H, 0, 0)   (* RST: nu ramanem legati *)
    ELSIF tRst THEN r := 0
    ELSE r := -1
    END;
    tSt := 0
    RETURN r
  END Usa;

  PROCEDURE Usi;
    VAR pp: ARRAY 12 OF INTEGER; i, r, nd, ni, nt: INTEGER;
  BEGIN
    pp[0] := 21; pp[1] := 22; pp[2] := 23; pp[3] := 53; pp[4] := 80; pp[5] := 139;
    pp[6] := 443; pp[7] := 445; pp[8] := 7547; pp[9] := 8080; pp[10] := 8443; pp[11] := 49152;
    ArataIp("--- 2. Usile routerului ", gw); S(" ---"); L;
    IF ~MacPentru(gw, tMac) THEN S("  routerul nu raspunde la ARP"); L
    ELSE
      CopiaA(tIp, gw, 4); nd := 0; ni := 0; nt := 0;
      S("  deschise:");
      FOR i := 0 TO 11 DO
        r := Usa(pp[i]);
        IF r = 1 THEN C(" "); N(pp[i]); NumePort(pp[i]); C(","); INC(nd)
        ELSIF r = 0 THEN INC(ni)
        ELSE INC(nt)
        END
      END;
      IF nd = 0 THEN S(" niciuna dintre cele 12 incercate") END; L;
      S("  inchise: "); N(ni); S(", tac (filtrate): "); N(nt); L
    END
  END Usi;

  (* ---------- 3. URECHEA ---------- *)

  PROCEDURE Port(pr, sp, dp: INTEGER);   (* tine minte portul (cel mai mic dintre sursa si destinatie) *)
    VAR k, i: INTEGER; e: BOOLEAN;
  BEGIN
    k := pr * 65536 + Min(sp, dp); i := 0; e := FALSE;
    WHILE ~e & (i < np) DO IF pKey[i] = k THEN INC(pNr[i]); e := TRUE END; INC(i) END;
    IF ~e & (np < MP) THEN pKey[np] := k; pNr[np] := 1; INC(np) END
  END Port;

  PROCEDURE Sursa(a: INTEGER);   (* tine minte MAC-ul celui care a vorbit *)
    VAR hi, lo, i: INTEGER; e: BOOLEAN;
  BEGIN
    hi := G(a) * 65536 + G(a + 1) * 256 + G(a + 2); lo := G(a + 3) * 65536 + G(a + 4) * 256 + G(a + 5);
    i := 0; e := FALSE;
    WHILE ~e & (i < ns) DO IF (sHi[i] = hi) & (sLo[i] = lo) THEN e := TRUE END; INC(i) END;
    IF ~e & (ns < MV) THEN sHi[ns] := hi; sLo[ns] := lo; INC(ns) END
  END Sursa;

  PROCEDURE Urechea;
    VAR t0, n, nl, tot, cA, c4, cT, cU, cI, c6, cO, cB, et, h, pr, p, sp, dp, nh, i, k: INTEGER;
  BEGIN
    S("--- 3. Urechea: ascult cablul "); N(SECUNDE); S(" de secunde ---"); L;
    IF tip = 1 THEN W(bar + 100H, Pune1(Pune1(R(bar + 100H), 3), 4)) END;   (* e1000: tot traficul (UPE, MPE) *)
    (* Realtek: RInit a pus deja "toate pachetele" (AAP) *)
    nl := 0; tot := 0; cA := 0; c4 := 0; cT := 0; cU := 0; cI := 0; c6 := 0; cO := 0; cB := 0; np := 0; ns := 0;
    t0 := Ceas.Ms();
    WHILE Ceas.Ms() - t0 < SECUNDE * 1000 DO
      n := Primeste();
      IF n > 14 THEN
        INC(tot); IF ODD(G(rx)) THEN INC(cB) END; Sursa(rx + 6);
        et := G16(rx + 12);
        IF et = 806H THEN
          INC(cA);
          IF nl < RANDURI THEN
            S("  ARP  "); IpM(rx + 28);
            IF G16(rx + 20) = 1 THEN S(" intreaba cine e "); IpM(rx + 38) ELSE S(" raspunde: sunt eu") END;
            L; INC(nl)
          END
        ELSIF et = 800H THEN
          INC(c4); h := rx + 14; pr := G(h + 9); p := h + G(h) MOD 16 * 4; sp := 0; dp := 0;
          IF (pr = 6) OR (pr = 17) THEN
            sp := G16(p); dp := G16(p + 2); Port(pr, sp, dp);
            IF pr = 6 THEN INC(cT) ELSE INC(cU) END
          ELSIF pr = 1 THEN INC(cI)
          END;
          IF nl < RANDURI THEN
            IF pr = 6 THEN S("  TCP  ") ELSIF pr = 17 THEN S("  UDP  ") ELSIF pr = 1 THEN S("  ICMP ") ELSE S("  IP   ") END;
            IpM(h + 12); IF (pr = 6) OR (pr = 17) THEN C(":"); N(sp) END;
            S(" -> "); IpM(h + 16); IF (pr = 6) OR (pr = 17) THEN C(":"); N(dp); NumePort(Min(sp, dp)) END;
            L; INC(nl)
          END
        ELSIF et = 86DDH THEN
          INC(c6); nh := G(rx + 20);
          IF (nh = 6) OR (nh = 17) THEN Port(nh, G16(rx + 54), G16(rx + 56)) END;
          IF nl < RANDURI THEN
            S("  IPv6 de la "); MacM(rx + 6);
            IF nh = 17 THEN S(" UDP "); N(G16(rx + 56)); NumePort(Min(G16(rx + 54), G16(rx + 56)))
            ELSIF nh = 6 THEN S(" TCP "); N(G16(rx + 56)); NumePort(Min(G16(rx + 54), G16(rx + 56)))
            ELSIF nh = 58 THEN S(" ICMPv6")
            END;
            L; INC(nl)
          END
        ELSE INC(cO)
        END
      END
    END;
    S("  pachete: "); N(tot); S(" (pentru toti: "); N(cB); S("), de la "); N(ns); S(" dispozitive"); L;
    S("  ARP "); N(cA); S(", IPv4 "); N(c4); S(" (TCP "); N(cT); S(", UDP "); N(cU); S(", ICMP "); N(cI);
    S("), IPv6 "); N(c6); S(", altele "); N(cO); L;
    IF np > 0 THEN
      S("  porturi:"); k := 0;
      FOR i := 0 TO np - 1 DO
        IF pKey[i] DIV 65536 = 6 THEN S(" tcp/") ELSE S(" udp/") END;
        N(pKey[i] MOD 65536); NumePort(pKey[i] MOD 65536); S(" x"); N(pNr[i]); C(";");
        INC(k); IF (k MOD 5 = 0) & (i < np - 1) THEN L; S("         ") END
      END;
      L
    END;
    S("  (pe switch-ul routerului auzi doar ce e pentru toti si ce e pentru laptop)"); L
  END Urechea;

  (* ---------- programul ---------- *)

  PROCEDURE Porneste;
    VAR b, s, f, b0, s0, f0, v, id, cl, cp, pm, k, t0, n: INTEGER; bun: BOOLEAN;
  BEGIN
    Fisier.Nou("retea6b.txt");
    S("Retea6b: trusa de retea, din Oberon (doar pentru reteaua ta)"); L;
    b0 := -1; s0 := 0; f0 := 0; id := 0;
    FOR b := 0 TO 15 DO FOR s := 0 TO 31 DO FOR f := 0 TO 7 DO
      IF b0 < 0 THEN
        v := Pci(b, s, f, 0);
        IF v MOD 10000H # 0FFFFH THEN
          cl := ASR(Pci(b, s, f, 8), 16) MOD 10000H;
          IF cl = 200H THEN id := v; b0 := b; s0 := s; f0 := f END
        END
      END
    END END END;
    bun := b0 >= 0;
    IF ~bun THEN S("n-am gasit placa de retea prin cablu"); L
    ELSE
      S("placa "); Hex(id MOD 10000H, 4); C(":"); Hex(ASR(id, 16) MOD 10000H, 4);
      S(" la "); Hex(b0, 2); C(":"); Hex(s0, 2); C("."); Hex(f0, 1);
      cp := Pci(b0, s0, f0, 34H) MOD 256; k := 0;   (* trezire in D0, daca dormea *)
      WHILE (cp # 0) & (k < 20) DO
        v := Pci(b0, s0, f0, cp);
        IF v MOD 256 = 1 THEN
          pm := Pci(b0, s0, f0, cp + 4);
          IF pm MOD 4 # 0 THEN PciScrie(b0, s0, f0, cp + 4, pm - pm MOD 4); Ceas.Asteapta(50) END
        END;
        cp := ASR(v, 8) MOD 256; INC(k)
      END;
      PciScrie(b0, s0, f0, 4, Pune1(Pune1(Pune1(Pci(b0, s0, f0, 4), 0), 1), 2));   (* IO, memorie, DMA *)
      m := (SYSTEM.ADR(mem[0]) + 4095) DIV 4096 * 4096;
      rxr := m; txr := m + 1000H; rxb := m + 2000H; txb := m + 12000H;
      tx := m + 22000H; rx := m + 22800H; ud := m + 23000H; q := m + 23800H; td := m + 24000H;
      Zero(m, 24000H);
      IF id MOD 10000H = 8086H THEN tip := 1; bar := Si(Pci(b0, s0, f0, 10H), -16); EInit
      ELSIF id MOD 10000H = 10ECH THEN
        tip := 2; v := Pci(b0, s0, f0, 10H);
        IF ASR(id, 16) MOD 10000H = 8139H THEN S(" - Realtek 8139 (cip vechi): inca nu"); bun := FALSE
        ELSIF ~Bit(v, 0) THEN S(" - Realtek fara porturi IO: inca nu"); bun := FALSE
        ELSE io := Si(v, -4); RInit
        END
      ELSE S(" - placa necunoscuta: trimite poza lui Claude"); bun := FALSE
      END;
      L
    END;
    IF bun THEN
      t0 := Ceas.Ms(); WHILE ~Legat() & (Ceas.Ms() - t0 < 8000) DO n := 0 END;
      IF ~Legat() THEN S("cablu: fara legatura (e bagat?). Incerc oricum."); L END;
      Ceas.Asteapta(1000);
      masca[0] := 255; masca[1] := 255; masca[2] := 255; masca[3] := 0;
      tL := 40000; ipid := 1; xid := 5A7A0006H; vn := 0;
      IF ~Dhcp() THEN
        S("DHCP: niciun raspuns de la router. Ascult oricum, sa vedem daca vine ceva pe cablu:"); L;
        Urechea
      ELSE
        ArataIp("DHCP: adresa ", ip); ArataIp(", router ", gw);
        S(", masca "); N(masca[0]); C("."); N(masca[1]); C("."); N(masca[2]); C("."); N(masca[3]); L;
        Vecinii;
        Usi;
        Urechea;
        S("GATA."); L
      END
    END;
    S("Scris si pe stick: PIXIPOGO/retea6b.txt (fa si o poza)"); L;
    Fisier.Inchide
  END Porneste;

BEGIN
  Porneste
END Retea6b.
