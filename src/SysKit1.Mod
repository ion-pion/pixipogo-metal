MODULE SysKit1;  (* SYSKIT 1 (30 nov 2026): totul dintr-un rand, in Byz7:
       ruleaza /sdcard/Download/SysKit1.Mod
     Ce face:
       1. despacheteaza /sdcard/Download/Sys1.zip in casa lui Byz7 (si pune metal9.S in Download);
       2. compileaza compilatorul cu SYSTEM: XLR XLIO XLS XLB XLM XLG XLP, apoi OLLX11;
       3. OLLX11.Proba: Sistem1.Mod -> Download/Sistem1.elf (de pornit in QEMU, in Termux).
     Pion & Claude, 30.11.2026 *)

  IMPORT Out, Nucleu, Dosar;

  VAR ok: BOOLEAN; r: INTEGER;

  PROCEDURE C(f: ARRAY OF CHAR);
    VAR e: ARRAY 512 OF CHAR;
  BEGIN
    IF ok THEN
      Out.String("   "); Out.String(f); Out.Ln;
      ok := Nucleu.Compileaza(f);
      IF ~ok THEN Nucleu.Eroare(e); Out.String("   n-a mers: "); Out.String(e); Out.Ln END
    END
  END C;

BEGIN
  Out.String("SysKit1: OLL cu SYSTEM (OLLX11) si proba Sistem1"); Out.Ln;
  ok := Dosar.Schimba("~");   (* OLLX11 cauta Sistem1.Mod in dosarul curent *)
  r := Nucleu.Sh("cd ~ && unzip -o -q /sdcard/Download/Sys1.zip && cp -f ~/metal9.S /sdcard/Download/metal9.S && echo '1/3 despachetat'");
  ok := r = 0;
  IF ~ok THEN Out.String("nu gasesc Download/Sys1.zip (sau unzip a dat eroare)"); Out.Ln END;
  IF ok THEN Out.String("2/3 compilez compilatorul:"); Out.Ln END;
  C("~/XLR.Mod"); C("~/XLIO.Mod"); C("~/XLS.Mod"); C("~/XLB.Mod"); C("~/XLM.Mod"); C("~/XLG.Mod"); C("~/XLP.Mod");
  C("~/OLLX11.Mod");
  IF ok THEN
    Out.String("3/3 Sistem1 pentru laptop:"); Out.Ln;
    r := Nucleu.Cheama("OLLX11", "Proba");
    IF r # 0 THEN Out.String("OLLX11.Proba a intors "); Out.Int(r, 0); Out.Ln END
  END
END SysKit1.
