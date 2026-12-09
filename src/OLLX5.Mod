MODULE OLLX5; (* OLLX 5 (27 Nov 2026, Pixipogo Metal etapa 3: metal4.S cu ceasul adevarat si mouse-ul PS/2 pentru Motor2): OLL2 cu tinta x86_64, fara sistem dedesubt.
     Face din module Oberon un nucleu pentru laptop (ELF cu antet Multiboot), pornit de metal4.S.
     In Download trebuie sa fie: metal4.S, metal0.ld si modulele tale.
     Compileaza-l o data in Byz7:
       compileaza OLLX5.Mod
     apoi:
       OLLX5.Metal Salut1.Mod        scrie Download/Salut1.elf
     Proba, in Termux:
       qemu-system-x86_64 -kernel /sdcard/Download/Salut1.elf -serial stdio -display none -no-reboot
     Daca legarea nu merge, lista "undefined symbol" spune ce functii ale lui OLL trebuie scrise pentru metal.
   Pion & Claude *)

  IMPORT Out, Strings, Param, Nucleu, LLS, LLP;

  CONST N = 16384;

  TYPE Sir = ARRAY N OF CHAR;

  (* Prog.Mod -> dst = Prog.ll, nume = Prog *)
  PROCEDURE Nume(src: ARRAY OF CHAR; VAR dst, nume: ARRAY OF CHAR);
    VAR i, k, a: INTEGER;
  BEGIN
    i := 0; WHILE (src[i] # 0X) & (i < LEN(dst) - 4) DO dst[i] := src[i]; INC(i) END;
    k := i;
    WHILE (k > 0) & (dst[k - 1] # ".") & (dst[k - 1] # "/") DO DEC(k) END;
    IF (k = 0) OR (dst[k - 1] = "/") THEN k := i + 1; dst[i] := "." END;
    dst[k] := "l"; dst[k + 1] := "l"; dst[k + 2] := 0X;
    a := k - 1; WHILE (a > 0) & (src[a - 1] # "/") DO DEC(a) END;
    i := 0; WHILE a + i < k - 1 DO nume[i] := src[a + i]; INC(i) END;
    nume[i] := 0X
  END Nume;

  PROCEDURE Compileaza(src: ARRAY OF CHAR; VAR dst: ARRAY OF CHAR; principal: BOOLEAN): BOOLEAN;
    VAR n, i: INTEGER; nume: Sir;
  BEGIN
    Nume(src, dst, nume);
    n := LLP.Compile(src, dst, principal);
    IF n < 0 THEN Out.String("nu gasesc "); Out.String(src); Out.Ln
    ELSIF n > 0 THEN
      FOR i := 0 TO n - 1 DO
        Out.String(src); Out.Char(":"); Out.Int(LLS.errLine[i], 0); Out.Char(":");
        Out.Int(LLS.errCol[i], 0); Out.String(": "); Out.String(LLS.errMsg[i]); Out.Ln
      END;
      Out.Int(n, 0); Out.String(" erori"); Out.Ln
    END
    RETURN n = 0
  END Compileaza;

  PROCEDURE Metal*;   (* OLLX5.Metal A.Mod B.Mod Prog.Mod: nucleu x86_64 in Download/Prog.elf *)
    VAR src, dst, nume, c, obiecte: Sir; r, i, n: INTEGER; ok: BOOLEAN;
  BEGIN
    n := Param.Nr();
    IF n = 0 THEN Out.String("folosire: OLLX5.Metal Prog.Mod   sau  OLLX5.Metal A.Mod B.Mod Prog.Mod"); Out.Ln
    ELSE
      ok := TRUE; i := 0;
      c := "L=$EULA_LIB; Z=$L/libzig.so; D=/sdcard/Download; T=$TMPDIR/ollx; mkdir -p $T $TMPDIR/oll-zig; ";
      Strings.Append("export ZIG_LIB_DIR=$TMPDIR/oll-zig ZIG_GLOBAL_CACHE_DIR=$TMPDIR/oll-zig ZIG_LOCAL_CACHE_DIR=$TMPDIR/oll-zig; ", c);
      Strings.Append("$Z clang --target=x86_64-unknown-none -c $D/metal4.S -o $T/metal0.o && ", c);
      obiecte := "";
      Out.String("1/2 OLLX5: "); Out.Int(n, 0); Out.String(" modul(e) pentru x86_64"); Out.Ln;
      WHILE ok & (i < n) DO
        Param.Str(i, src);
        ok := Compileaza(src, dst, i = n - 1);
        IF ok THEN   (* fara randurile target (erau pentru ARM64), apoi .o pentru x86_64 *)
          Nume(src, dst, nume);
          Strings.Append("sed '/^target /d' '", c); Strings.Append(dst, c); Strings.Append("' > $T/", c);
          Strings.Append(nume, c); Strings.Append(".ll && ", c);
          Strings.Append("$Z clang --target=x86_64-unknown-none -ffreestanding -fno-pic -mno-red-zone -O2 -Wno-override-module -c $T/", c);
          Strings.Append(nume, c); Strings.Append(".ll -o $T/", c); Strings.Append(nume, c); Strings.Append(".o && ", c);
          Strings.Append(" $T/", obiecte); Strings.Append(nume, obiecte); Strings.Append(".o", obiecte)
        END;
        INC(i)
      END;
      IF ok THEN
        Out.String("2/2 legare: metal4 + module -> Download/"); Out.String(nume); Out.String(".elf"); Out.Ln;
        Strings.Append("$Z ld.lld -T $D/metal0.ld -nostdlib -static -o $D/", c); Strings.Append(nume, c);
        Strings.Append(".elf $T/metal0.o", c); Strings.Append(obiecte, c);
        Strings.Append(" && echo 'gata: Download/", c); Strings.Append(nume, c); Strings.Append(".elf'", c);
        r := Nucleu.Sh(c);
        IF r # 0 THEN Out.String("(n-a mers: codul "); Out.Int(r, 0); Out.String(". Trimite-i lui Claude mesajele de mai sus.)"); Out.Ln END
      END
    END
  END Metal;

END OLLX5.
