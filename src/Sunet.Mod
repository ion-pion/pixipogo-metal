MODULE Sunet; (* Cub v23: cipul de sunet din runner, ca AY-ul de la Spectrum 128 / HC.
  8 voci (0..7), sintetizate in Android; Oberon doar da notele, prin registrele -32 / -28.
  Forme: Sinus, Patrat, Triunghi, Dinte, Zgomot, Coarda (coarda ciupita, Karplus-Strong).
  Nota(voce, frecventa in Hz, forma, volum 0..100, durata ms)     NotaR: frecventa REAL (ex. Z7)
  Anvelopa(voce, atac ms, cadere ms)  (0 = implicit 5 / 60 ms)    Opreste(voce)    Volum(0..100)
  Sunet.Test canta o gama scurta cu toate formele. *)
  IMPORT SYSTEM, Kernel;

  CONST RegSel = -32; RegVal = -28; Baza = 1024;
    Sinus* = 0; Patrat* = 1; Triunghi* = 2; Dinte* = 3; Zgomot* = 4; Coarda* = 5;

  PROCEDURE Camp(voce, camp, v: INTEGER);
  BEGIN SYSTEM.PUT(RegSel, Baza + voce * 16 + camp); SYSTEM.PUT(RegVal, v)
  END Camp;

  PROCEDURE Anvelopa*(voce, atac, cadere: INTEGER);
  BEGIN Camp(voce, 4, atac); Camp(voce, 5, cadere)
  END Anvelopa;

  PROCEDURE NotaR*(voce: INTEGER; frecv: REAL; forma, volum, durata: INTEGER);
  BEGIN
    IF (voce >= 0) & (voce < 8) THEN
      Camp(voce, 0, FLOOR(frecv * 100.0 + 0.5)); Camp(voce, 1, forma);
      Camp(voce, 2, volum); Camp(voce, 3, durata); Camp(voce, 6, 1)
    END
  END NotaR;

  PROCEDURE Nota*(voce, frecv, forma, volum, durata: INTEGER);
  BEGIN NotaR(voce, FLT(frecv), forma, volum, durata)
  END Nota;

  PROCEDURE Opreste*(voce: INTEGER);
  BEGIN Camp(voce, 6, 0)
  END Opreste;

  PROCEDURE Volum*(v: INTEGER);   (* volumul general *)
  BEGIN Camp(15, 2, v)
  END Volum;

  PROCEDURE Asteapta(ms: INTEGER);
    VAR t: INTEGER;
  BEGIN t := Kernel.Time() + ms; REPEAT UNTIL Kernel.Time() >= t
  END Asteapta;

  PROCEDURE Test*;   (* do-re-mi-fa-sol-la pe fiecare forma, apoi un acord de coarde *)
    VAR f, i: INTEGER; g: ARRAY 6 OF INTEGER;
  BEGIN
    g[0] := 262; g[1] := 294; g[2] := 330; g[3] := 349; g[4] := 392; g[5] := 440;
    FOR f := Sinus TO Coarda DO
      FOR i := 0 TO 5 DO Nota(0, g[i], f, 70, 120); Asteapta(150) END;
      Asteapta(150)
    END;
    Nota(1, 262, Coarda, 70, 1500); Nota(2, 330, Coarda, 70, 1500); Nota(3, 392, Coarda, 70, 1500); Asteapta(1600)
  END Test;

END Sunet.
