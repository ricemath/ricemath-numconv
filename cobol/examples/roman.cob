      * Example: Roman numeral, English words, base 16 and a parse.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ROMAN.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY RMSTATUS.
       COPY RMI128.
       01  WS-OUT        PIC X(200).
       01  WS-NEEDED     BINARY-C-LONG UNSIGNED.
       01  WS-STATUS     BINARY-LONG.
       01  WS-ROMAN-IN   BINARY-SHORT UNSIGNED VALUE 2026.
       01  WS-TEXT       PIC X(2) VALUE "ff".
       01  WS-BASE       BINARY-LONG UNSIGNED VALUE 16.
       01  WS-LEN        BINARY-C-LONG UNSIGNED VALUE 2.
       01  WS-NUMBER     PIC -9(5).
       PROCEDURE DIVISION.
           CALL "rm_numconv_write_roman" USING
               BY VALUE WS-ROMAN-IN
               BY REFERENCE WS-OUT
               BY VALUE LENGTH OF WS-OUT
               BY REFERENCE WS-NEEDED
               BY VALUE 0
               RETURNING WS-STATUS
           DISPLAY WS-OUT(1:WS-NEEDED)
           MOVE -1 TO RM-I128-HIGH
           MOVE 18446744073709551495 TO RM-I128-LOW
           CALL "rm_numconv_write_cardinal" USING
               BY VALUE RM-I128-HIGH
               BY VALUE RM-I128-LOW
               BY REFERENCE WS-OUT
               BY VALUE LENGTH OF WS-OUT
               BY REFERENCE WS-NEEDED
               BY VALUE 0
               RETURNING WS-STATUS
           DISPLAY WS-OUT(1:WS-NEEDED)
           MOVE 0 TO RM-I128-HIGH
           MOVE 255 TO RM-I128-LOW
           CALL "rm_numconv_write_radix" USING
               BY VALUE RM-I128-HIGH
               BY VALUE RM-I128-LOW
               BY VALUE WS-BASE
               BY REFERENCE WS-OUT
               BY VALUE LENGTH OF WS-OUT
               BY REFERENCE WS-NEEDED
               BY VALUE 0
               RETURNING WS-STATUS
           DISPLAY WS-OUT(1:WS-NEEDED)
           CALL "rm_numconv_parse_radix" USING
               BY REFERENCE WS-TEXT
               BY VALUE WS-LEN
               BY VALUE WS-BASE
               BY REFERENCE RM-I128
               BY VALUE 0
               RETURNING WS-STATUS
           MOVE RM-I128-LOW TO WS-NUMBER
           DISPLAY FUNCTION TRIM(WS-NUMBER)
           STOP RUN.
