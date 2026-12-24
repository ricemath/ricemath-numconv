*> Replays tests/fixtures/values.tsv against the COBOL binding of
*> the C library, then checks rejected input. All 12 functions run.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REPLAY.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT FIXTURES ASSIGN TO WS-PATH
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  FIXTURES.
       01  FX-LINE           PIC X(2000).
       WORKING-STORAGE SECTION.
       COPY RMSTATUS.
       COPY RMDETAIL.
       COPY RMI128.
       COPY RMI128 REPLACING ==RM-I128== BY ==RM-BACK==
                             ==RM-I128-HIGH== BY ==RM-BACK-HIGH==
                             ==RM-I128-LOW== BY ==RM-BACK-LOW==.
       COPY RMU128.
       01  WS-PATH           PIC X(1024).
       01  WS-FS             PIC XX.
       01  WS-TAB            PIC X VALUE X"09".
       01  WS-FN             PIC X(32).
       01  WS-ARGS           PIC X(200).
       01  WS-ERR            PIC X(16).
       01  WS-WANT           PIC X(1000).
       01  WS-SCALE          PIC X(16).
       01  WS-A1             PIC X(200).
       01  WS-A2             PIC X(16).
       01  WS-GOT            PIC X(1000).
       01  WS-NEEDED         BINARY-C-LONG UNSIGNED.
       01  WS-STATUS         BINARY-LONG.
       01  WS-LEN            BINARY-C-LONG UNSIGNED.
       01  WS-WANT-LEN       BINARY-C-LONG UNSIGNED.
       01  WS-ARG-LEN        BINARY-C-LONG UNSIGNED.
       01  WS-BASE           BINARY-LONG UNSIGNED.
       01  WS-TEN            BINARY-LONG UNSIGNED VALUE 10.
       01  WS-SHORT          BINARY-SHORT UNSIGNED.
       01  WS-SHORT-BACK     BINARY-SHORT UNSIGNED.
       01  WS-ROWS           BINARY-LONG VALUE 0.
       01  WS-FAILS          BINARY-LONG VALUE 0.
       01  WS-WHAT           PIC X(60).
       01  WS-ROUND          PIC X VALUE "Y".
       01  WS-DUMMY          PIC X(8).
       PROCEDURE DIVISION.
       MAIN.
           ACCEPT WS-PATH FROM ENVIRONMENT "NUMCONV_ROOT"
           IF WS-PATH = SPACES
               MOVE ".." TO WS-PATH
           END-IF
           STRING FUNCTION TRIM(WS-PATH) "/tests/fixtures/values.tsv"
               DELIMITED BY SIZE INTO WS-PATH
           OPEN INPUT FIXTURES
           IF WS-FS NOT = "00"
               DISPLAY "cannot open fixture file " WS-FS
               STOP RUN RETURNING 1
           END-IF
           PERFORM FOREVER
               READ FIXTURES AT END EXIT PERFORM END-READ
               IF FX-LINE(1:1) NOT = "#" AND FX-LINE(1:8) NOT = "function"
                   ADD 1 TO WS-ROWS
                   PERFORM ROW
               END-IF
           END-PERFORM
           CLOSE FIXTURES
           IF WS-ROWS < 4000
               MOVE "too few fixture rows" TO WS-WHAT
               PERFORM FAIL
           END-IF
           PERFORM REJECTED-INPUT
           IF WS-FAILS > 0
               DISPLAY "FAILED: " WS-FAILS " checks"
               STOP RUN RETURNING 1
           END-IF
           DISPLAY "COBOL: all 12 functions, fixture rows and error "
               "cases passed: " WS-ROWS
           STOP RUN.

       FAIL.
           ADD 1 TO WS-FAILS
           DISPLAY "FAIL: " FUNCTION TRIM(WS-WHAT) " | "
               FUNCTION TRIM(WS-FN) " " FUNCTION TRIM(WS-ARGS).

       ROW.
           MOVE SPACES TO WS-FN WS-ARGS WS-ERR WS-WANT WS-SCALE
           UNSTRING FX-LINE DELIMITED BY WS-TAB INTO
               WS-FN WS-ARGS COUNT IN WS-ARG-LEN
               WS-ERR WS-WANT WS-SCALE
           IF WS-FN(1:6) = "parse_"
               PERFORM CHECK-REJECTED
           ELSE
               PERFORM CHECK-WRITE
           END-IF.

       CHECK-REJECTED.
           MOVE "rejected input gives a status" TO WS-WHAT
           EVALUATE FUNCTION TRIM(WS-FN)
               WHEN "parse_roman"
                   PERFORM PARSE-ROMAN
               WHEN "parse_cardinal"
                   PERFORM PARSE-CARDINAL
               WHEN OTHER
                   MOVE "unknown parse fixture" TO WS-WHAT
                   PERFORM FAIL
                   EXIT PARAGRAPH
           END-EVALUATE
           IF WS-ERR(1:7) = "invalid"
               IF WS-STATUS NOT = RM-NUMCONV-INVALID PERFORM FAIL END-IF
           ELSE
               IF WS-STATUS = RM-NUMCONV-OK PERFORM FAIL END-IF
           END-IF.

       PARSE-ROMAN.
           MOVE WS-ARG-LEN TO WS-LEN
           CALL "rm_numconv_parse_roman" USING
               BY REFERENCE WS-ARGS BY VALUE WS-LEN
               BY REFERENCE WS-SHORT-BACK BY VALUE 0
               RETURNING WS-STATUS.

       PARSE-CARDINAL.
           MOVE WS-ARG-LEN TO WS-LEN
           CALL "rm_numconv_parse_cardinal" USING
               BY REFERENCE WS-ARGS BY VALUE WS-LEN
               BY REFERENCE RM-BACK BY VALUE 0
               RETURNING WS-STATUS.

*> Decimal text in WS-A1 to RM-I128, through the library itself.
       DECIMAL-TO-I128.
           COMPUTE WS-LEN = FUNCTION LENGTH(FUNCTION TRIM(WS-A1))
           CALL "rm_numconv_parse_radix" USING
               BY REFERENCE WS-A1 BY VALUE WS-LEN BY VALUE WS-TEN
               BY REFERENCE RM-I128 BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-OK
               MOVE "fixture number not read" TO WS-WHAT
               PERFORM FAIL
           END-IF.

       CHECK-WRITE.
           MOVE SPACES TO WS-A1 WS-A2
           UNSTRING WS-ARGS DELIMITED BY ";" INTO WS-A1 WS-A2
           MOVE "Y" TO WS-ROUND
           MOVE 0 TO WS-BASE
           IF WS-A2 NOT = SPACES
               COMPUTE WS-BASE = FUNCTION NUMVAL(WS-A2)
           END-IF
           PERFORM DECIMAL-TO-I128
           MOVE SPACES TO WS-GOT
           EVALUATE FUNCTION TRIM(WS-FN)
               WHEN "roman"
                   MOVE RM-I128-LOW TO WS-SHORT
                   CALL "rm_numconv_write_roman" USING
                       BY VALUE WS-SHORT
                       BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
                       BY REFERENCE WS-NEEDED BY VALUE 0
                       RETURNING WS-STATUS
               WHEN "cardinal"
                   CALL "rm_numconv_write_cardinal" USING
                       BY VALUE RM-I128-HIGH BY VALUE RM-I128-LOW
                       BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
                       BY REFERENCE WS-NEEDED BY VALUE 0
                       RETURNING WS-STATUS
               WHEN "ordinal"
                   MOVE "N" TO WS-ROUND
                   MOVE RM-I128-HIGH TO RM-U128-HIGH
                   MOVE RM-I128-LOW TO RM-U128-LOW
                   CALL "rm_numconv_write_ordinal" USING
                       BY VALUE RM-U128-HIGH BY VALUE RM-U128-LOW
                       BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
                       BY REFERENCE WS-NEEDED BY VALUE 0
                       RETURNING WS-STATUS
               WHEN "ordinal_number"
                   MOVE "N" TO WS-ROUND
                   MOVE RM-I128-HIGH TO RM-U128-HIGH
                   MOVE RM-I128-LOW TO RM-U128-LOW
                   CALL "rm_numconv_write_ordinal_number" USING
                       BY VALUE RM-U128-HIGH BY VALUE RM-U128-LOW
                       BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
                       BY REFERENCE WS-NEEDED BY VALUE 0
                       RETURNING WS-STATUS
               WHEN "radix"
                   CALL "rm_numconv_write_radix" USING
                       BY VALUE RM-I128-HIGH BY VALUE RM-I128-LOW
                       BY VALUE WS-BASE
                       BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
                       BY REFERENCE WS-NEEDED BY VALUE 0
                       RETURNING WS-STATUS
               WHEN "negative_radix"
                   CALL "rm_numconv_write_negative_radix" USING
                       BY VALUE RM-I128-HIGH BY VALUE RM-I128-LOW
                       BY VALUE WS-BASE
                       BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
                       BY REFERENCE WS-NEEDED BY VALUE 0
                       RETURNING WS-STATUS
               WHEN "balanced_ternary"
                   CALL "rm_numconv_write_balanced_ternary" USING
                       BY VALUE RM-I128-HIGH BY VALUE RM-I128-LOW
                       BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
                       BY REFERENCE WS-NEEDED BY VALUE 0
                       RETURNING WS-STATUS
               WHEN OTHER
                   MOVE "unknown fixture function" TO WS-WHAT
                   PERFORM FAIL
                   EXIT PARAGRAPH
           END-EVALUATE
           IF WS-STATUS NOT = RM-NUMCONV-OK
               MOVE "write failed" TO WS-WHAT
               PERFORM FAIL
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-WANT-LEN = FUNCTION LENGTH(FUNCTION TRIM(WS-WANT))
           IF WS-NEEDED NOT = WS-WANT-LEN
              OR WS-GOT(1:WS-NEEDED) NOT = WS-WANT(1:WS-WANT-LEN)
               MOVE "text differs from the fixture" TO WS-WHAT
               PERFORM FAIL
               EXIT PARAGRAPH
           END-IF
           IF WS-ROUND = "Y"
               PERFORM ROUND-TRIP
           END-IF.

       ROUND-TRIP.
           MOVE WS-WANT-LEN TO WS-LEN
           MOVE -1 TO RM-BACK-HIGH
           MOVE 0 TO RM-BACK-LOW
           EVALUATE FUNCTION TRIM(WS-FN)
               WHEN "roman"
                   CALL "rm_numconv_parse_roman" USING
                       BY REFERENCE WS-WANT BY VALUE WS-LEN
                       BY REFERENCE WS-SHORT-BACK BY VALUE 0
                       RETURNING WS-STATUS
                   MOVE 0 TO RM-BACK-HIGH
                   MOVE WS-SHORT-BACK TO RM-BACK-LOW
               WHEN "cardinal"
                   CALL "rm_numconv_parse_cardinal" USING
                       BY REFERENCE WS-WANT BY VALUE WS-LEN
                       BY REFERENCE RM-BACK BY VALUE 0
                       RETURNING WS-STATUS
               WHEN "radix"
                   CALL "rm_numconv_parse_radix" USING
                       BY REFERENCE WS-WANT BY VALUE WS-LEN
                       BY VALUE WS-BASE
                       BY REFERENCE RM-BACK BY VALUE 0
                       RETURNING WS-STATUS
               WHEN "negative_radix"
                   CALL "rm_numconv_parse_negative_radix" USING
                       BY REFERENCE WS-WANT BY VALUE WS-LEN
                       BY VALUE WS-BASE
                       BY REFERENCE RM-BACK BY VALUE 0
                       RETURNING WS-STATUS
               WHEN OTHER
                   CALL "rm_numconv_parse_balanced_ternary" USING
                       BY REFERENCE WS-WANT BY VALUE WS-LEN
                       BY REFERENCE RM-BACK BY VALUE 0
                       RETURNING WS-STATUS
           END-EVALUATE
           IF WS-STATUS NOT = RM-NUMCONV-OK OR RM-BACK NOT = RM-I128
               MOVE "round trip" TO WS-WHAT
               PERFORM FAIL
           END-IF.

       REJECTED-INPUT.
*> Each call must give a status and the program must go on.
           MOVE "roman 0 rejected" TO WS-WHAT
           MOVE 0 TO WS-SHORT
           CALL "rm_numconv_write_roman" USING
               BY VALUE WS-SHORT BY REFERENCE WS-GOT
               BY VALUE LENGTH OF WS-GOT BY REFERENCE WS-NEEDED
               BY REFERENCE RM-DETAIL RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-INVALID PERFORM FAIL END-IF
           IF RM-DETAIL-REASON-LEN = 0
               MOVE "detail has a reason" TO WS-WHAT PERFORM FAIL
           END-IF
           MOVE "roman 4000 rejected" TO WS-WHAT
           MOVE 4000 TO WS-SHORT
           CALL "rm_numconv_write_roman" USING
               BY VALUE WS-SHORT BY REFERENCE WS-GOT
               BY VALUE LENGTH OF WS-GOT BY REFERENCE WS-NEEDED
               BY VALUE 0 RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-INVALID PERFORM FAIL END-IF
           MOVE "base 1 rejected" TO WS-WHAT
           MOVE 0 TO RM-I128-HIGH MOVE 5 TO RM-I128-LOW
           MOVE 1 TO WS-BASE
           CALL "rm_numconv_write_radix" USING
               BY VALUE RM-I128-HIGH BY VALUE RM-I128-LOW
               BY VALUE WS-BASE BY REFERENCE WS-GOT
               BY VALUE LENGTH OF WS-GOT BY REFERENCE WS-NEEDED
               BY VALUE 0 RETURNING WS-STATUS
           IF WS-STATUS = RM-NUMCONV-OK PERFORM FAIL END-IF
           MOVE "base 37 rejected" TO WS-WHAT
           MOVE 37 TO WS-BASE
           CALL "rm_numconv_write_radix" USING
               BY VALUE RM-I128-HIGH BY VALUE RM-I128-LOW
               BY VALUE WS-BASE BY REFERENCE WS-GOT
               BY VALUE LENGTH OF WS-GOT BY REFERENCE WS-NEEDED
               BY VALUE 0 RETURNING WS-STATUS
           IF WS-STATUS = RM-NUMCONV-OK PERFORM FAIL END-IF
           MOVE "buffer too short gives length" TO WS-WHAT
           MOVE 16 TO WS-BASE
           CALL "rm_numconv_write_radix" USING
               BY VALUE RM-I128-HIGH BY VALUE RM-I128-LOW
               BY VALUE WS-BASE BY REFERENCE WS-GOT
               BY VALUE 0 BY REFERENCE WS-NEEDED
               BY VALUE 0 RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-LENGTH PERFORM FAIL END-IF
           MOVE "null input pointer gives null status" TO WS-WHAT
           CALL "rm_numconv_parse_cardinal" USING
               BY VALUE 0 BY VALUE 3
               BY REFERENCE RM-BACK BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-NULL PERFORM FAIL END-IF
           MOVE "cardinal text with and rejected" TO WS-WHAT
           MOVE "one and two" TO WS-A1
           MOVE 11 TO WS-LEN
           CALL "rm_numconv_parse_cardinal" USING
               BY REFERENCE WS-A1 BY VALUE WS-LEN
               BY REFERENCE RM-BACK BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-INVALID PERFORM FAIL END-IF
           MOVE "overflow in radix parse" TO WS-WHAT
           MOVE ALL "z" TO WS-A1
           MOVE 60 TO WS-LEN
           MOVE 36 TO WS-BASE
           CALL "rm_numconv_parse_radix" USING
               BY REFERENCE WS-A1 BY VALUE WS-LEN BY VALUE WS-BASE
               BY REFERENCE RM-BACK BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-OVERFLOW PERFORM FAIL END-IF
           MOVE "largest unsigned ordinal" TO WS-WHAT
           MOVE 18446744073709551615 TO RM-U128-HIGH RM-U128-LOW
           CALL "rm_numconv_write_ordinal_number" USING
               BY VALUE RM-U128-HIGH BY VALUE RM-U128-LOW
               BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
               BY REFERENCE WS-NEEDED BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-OK
              OR WS-GOT(1:WS-NEEDED) NOT =
                 "340282366920938463463374607431768211455th"
               PERFORM FAIL
           END-IF.
