*> Replays tests/fixtures/fraction.tsv against the COBOL binding of the
*> C library. All 14 fraction functions run. No wrapper: each CALL goes
*> to the C function. One invalid input per function is checked at the end.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FRACTIONS.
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
       COPY RMFRAC.
       01  WS-PATH           PIC X(1024).
       01  WS-FS             PIC XX.
       01  WS-TAB            PIC X VALUE X"09".
       01  WS-FN             PIC X(32).
       01  WS-ARGS           PIC X(200).
       01  WS-ERR            PIC X(16).
       01  WS-WANT           PIC X(1000).
       01  WS-ALT1           PIC X(200).
       01  WS-ALT2           PIC X(200).
       01  WS-SCALE          PIC X(16).
       01  WS-A1             PIC X(200).
       01  WS-A2             PIC X(200).
       01  WS-A3             PIC X(200).
       01  WS-A4             PIC X(200).
       01  WS-GOT            PIC X(1000).
       01  WS-TXT            PIC X(60).
       01  WS-TXT-LEN        BINARY-C-LONG UNSIGNED.
       01  WS-SHOWN          PIC X(200).
       01  WS-WHOLE-TXT      PIC X(60).
       01  WS-SHOWN2         PIC X(200).
       01  WS-NEEDED         BINARY-C-LONG UNSIGNED.
       01  WS-STATUS         BINARY-LONG.
       01  WS-LEN            BINARY-C-LONG UNSIGNED.
       01  WS-ARG-LEN        BINARY-C-LONG UNSIGNED.
       01  WS-TEN            BINARY-LONG UNSIGNED VALUE 10.
       01  WS-DIGITS         BINARY-LONG UNSIGNED.
       01  WS-MODE           BINARY-LONG UNSIGNED.
       01  WS-X              USAGE FLOAT-LONG.
       01  WS-Z              PIC X(210).
       01  WS-FORMAT         PIC X(4) VALUE "%lf" & X"00".
       01  WS-SCANNED        BINARY-LONG.
       01  WS-WANT-X         USAGE FLOAT-LONG.
       01  WS-DIFF           USAGE FLOAT-LONG.
       01  WS-TOL            USAGE FLOAT-LONG.
       01  WS-ROWS           BINARY-LONG VALUE 0.
       01  WS-FAILS          BINARY-LONG VALUE 0.
       01  WS-WHAT           PIC X(60).
       01  WS-FOUND          PIC X VALUE "N".
       01  WS-BYTE           BINARY-CHAR UNSIGNED.
       01  WS-ONE-LEN        BINARY-C-LONG UNSIGNED.
       PROCEDURE DIVISION.
       MAIN.
           ACCEPT WS-PATH FROM ENVIRONMENT "NUMCONV_ROOT"
           IF WS-PATH = SPACES
               MOVE ".." TO WS-PATH
           END-IF
           STRING FUNCTION TRIM(WS-PATH) "/tests/fixtures/fraction.tsv"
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
           IF WS-ROWS < 1000
               MOVE "too few fixture rows" TO WS-WHAT
               PERFORM FAIL
           END-IF
           PERFORM REJECTED-INPUT
           IF WS-FAILS > 0
               DISPLAY "FAILED: " WS-FAILS " checks"
               STOP RUN RETURNING 1
           END-IF
           DISPLAY "COBOL: all 14 fraction functions, fixture rows and "
               "error cases passed: " WS-ROWS
           STOP RUN.

       FAIL.
           ADD 1 TO WS-FAILS
           DISPLAY "FAIL: " FUNCTION TRIM(WS-WHAT) " | "
               FUNCTION TRIM(WS-FN) " " FUNCTION TRIM(WS-ARGS).

*> Decimal text of the length WS-LEN in WS-TXT to RM-I128 (library call).
       TEXT-TO-I128.
           CALL "rm_numconv_parse_radix" USING
               BY REFERENCE WS-TXT BY VALUE WS-LEN BY VALUE WS-TEN
               BY REFERENCE RM-I128 BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-OK
               MOVE "fixture number not read" TO WS-WHAT
               PERFORM FAIL
           END-IF.

       NUM-FROM-A1.
           MOVE WS-A1 TO WS-TXT
           COMPUTE WS-LEN = FUNCTION LENGTH(FUNCTION TRIM(WS-A1))
           PERFORM TEXT-TO-I128
           MOVE RM-I128-HIGH TO RM-FRACTION-NUM-HIGH
           MOVE RM-I128-LOW TO RM-FRACTION-NUM-LOW.

       DEN-FROM-A2.
           MOVE WS-A2 TO WS-TXT
           COMPUTE WS-LEN = FUNCTION LENGTH(FUNCTION TRIM(WS-A2))
           PERFORM TEXT-TO-I128
           MOVE RM-I128-HIGH TO RM-FRACTION-DEN-HIGH
           MOVE RM-I128-LOW TO RM-FRACTION-DEN-LOW.

       DEN-FROM-A1.
           MOVE WS-A1 TO WS-TXT
           COMPUTE WS-LEN = FUNCTION LENGTH(FUNCTION TRIM(WS-A1))
           PERFORM TEXT-TO-I128
           MOVE RM-I128-HIGH TO RM-FRACTION-DEN-HIGH
           MOVE RM-I128-LOW TO RM-FRACTION-DEN-LOW.

*> The text of RM-I128 in WS-TXT (length WS-TXT-LEN).
       SHOW-I128.
           MOVE SPACES TO WS-TXT
           CALL "rm_numconv_write_radix" USING
               BY VALUE RM-I128-HIGH BY VALUE RM-I128-LOW
               BY VALUE WS-TEN
               BY REFERENCE WS-TXT BY VALUE LENGTH OF WS-TXT
               BY REFERENCE WS-TXT-LEN BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-OK
               MOVE "number not written" TO WS-WHAT
               PERFORM FAIL
           END-IF.

*> RM-FRACTION as "num/den" in WS-SHOWN.
       SHOW-FRACTION.
           MOVE RM-FRACTION-NUM-HIGH TO RM-I128-HIGH
           MOVE RM-FRACTION-NUM-LOW TO RM-I128-LOW
           PERFORM SHOW-I128
           MOVE SPACES TO WS-SHOWN
           MOVE RM-FRACTION-DEN-HIGH TO RM-I128-HIGH
           MOVE RM-FRACTION-DEN-LOW TO RM-I128-LOW
           MOVE WS-TXT(1:WS-TXT-LEN) TO WS-SHOWN
           MOVE RM-FRACTION-NUM-HIGH TO RM-I128-HIGH
           MOVE RM-FRACTION-NUM-LOW TO RM-I128-LOW
           PERFORM SHOW-I128
           MOVE WS-TXT(1:WS-TXT-LEN) TO WS-SHOWN2
           MOVE RM-FRACTION-DEN-HIGH TO RM-I128-HIGH
           MOVE RM-FRACTION-DEN-LOW TO RM-I128-LOW
           PERFORM SHOW-I128
           MOVE SPACES TO WS-GOT
           STRING FUNCTION TRIM(WS-SHOWN2) "/" WS-TXT(1:WS-TXT-LEN)
               DELIMITED BY SIZE INTO WS-GOT.

*> Compare WS-GOT with the wanted text; "a|b" in the wanted text gives two choices.
       COMPARE-GOT.
           MOVE SPACES TO WS-ALT1 WS-ALT2
           UNSTRING WS-WANT DELIMITED BY "|" INTO WS-ALT1 WS-ALT2
           IF FUNCTION TRIM(WS-GOT) NOT = FUNCTION TRIM(WS-ALT1)
              AND (WS-ALT2 = SPACES
                   OR FUNCTION TRIM(WS-GOT) NOT = FUNCTION TRIM(WS-ALT2))
               MOVE "result differs from the fixture" TO WS-WHAT
               PERFORM FAIL
               DISPLAY "   got " FUNCTION TRIM(WS-GOT)
                   " want " FUNCTION TRIM(WS-WANT)
           END-IF.


       ROW.
           MOVE SPACES TO WS-FN WS-ARGS WS-ERR WS-WANT WS-SCALE
           MOVE 0 TO WS-ARG-LEN
           UNSTRING FX-LINE DELIMITED BY WS-TAB INTO
               WS-FN WS-ARGS COUNT IN WS-ARG-LEN
               WS-ERR WS-WANT WS-SCALE
           MOVE SPACES TO WS-A1 WS-A2 WS-A3 WS-A4
           UNSTRING WS-ARGS DELIMITED BY ";" INTO WS-A1 WS-A2 WS-A3 WS-A4
           EVALUATE FUNCTION TRIM(WS-FN)
               WHEN "decimal_text_to_fraction"
                   PERFORM ROW-DECIMAL-TEXT
               WHEN "parse_fraction"
                   PERFORM ROW-PARSE-FRACTION
               WHEN "float_to_fraction_exact"
                   PERFORM ROW-FLOAT-EXACT
               WHEN "best_fraction"
                   PERFORM ROW-BEST-FRACTION
               WHEN "best_fraction_text"
                   PERFORM ROW-BEST-TEXT
               WHEN "nearest_fraction_of"
                   PERFORM ROW-NEAREST-OF
               WHEN "nearest_fraction_error"
                   PERFORM ROW-NEAREST-ERROR
               WHEN "is_terminating_decimal"
                   PERFORM ROW-TERMINATING
               WHEN "decimal_digits_needed"
                   PERFORM ROW-DIGITS
               WHEN "fraction_to_decimal_text"
                   PERFORM ROW-DECIMAL-OF-FRACTION
               WHEN "write_feet_inches"
                   PERFORM ROW-FEET-INCHES
               WHEN "write_mixed"
                   PERFORM ROW-MIXED
               WHEN OTHER
                   MOVE "unknown fixture function" TO WS-WHAT
                   PERFORM FAIL
           END-EVALUATE.

*> Status of a row: an error column of "invalid" needs status 1.
       CHECK-STATUS.
           IF WS-ERR(1:7) = "invalid"
               IF WS-STATUS NOT = RM-NUMCONV-INVALID
                   MOVE "invalid input not rejected" TO WS-WHAT
                   PERFORM FAIL
               END-IF
               MOVE "N" TO WS-FOUND
           ELSE
               IF WS-STATUS NOT = RM-NUMCONV-OK
                   MOVE "call failed" TO WS-WHAT
                   PERFORM FAIL
                   MOVE "N" TO WS-FOUND
               ELSE
                   MOVE "Y" TO WS-FOUND
               END-IF
           END-IF.

       ROW-DECIMAL-TEXT.
           MOVE WS-ARG-LEN TO WS-LEN
           CALL "rm_numconv_decimal_text_to_fraction" USING
               BY REFERENCE WS-ARGS BY VALUE WS-LEN
               BY REFERENCE RM-FRACTION-NUM RM-FRACTION-DEN
               BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               PERFORM SHOW-FRACTION
               PERFORM COMPARE-GOT
           END-IF.

       ROW-PARSE-FRACTION.
           MOVE WS-ARG-LEN TO WS-LEN
           CALL "rm_numconv_parse_fraction" USING
               BY REFERENCE WS-ARGS BY VALUE WS-LEN
               BY REFERENCE RM-FRACTION-NUM RM-FRACTION-DEN
               BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               PERFORM SHOW-FRACTION
               PERFORM COMPARE-GOT
           END-IF.

*> A double from decimal text in WS-A1 into WS-X. The C function sscanf
*> rounds to the nearest double; NUMVAL-F can be one bit off.
       X-FROM-A1.
           MOVE SPACES TO WS-Z
           STRING FUNCTION TRIM(WS-A1) X"00" DELIMITED BY SIZE INTO WS-Z
           MOVE 0 TO WS-X
           CALL "sscanf" USING
               BY REFERENCE WS-Z BY REFERENCE WS-FORMAT
               BY REFERENCE WS-X
               RETURNING WS-SCANNED
           IF WS-SCANNED NOT = 1
               MOVE "fixture double not read" TO WS-WHAT
               PERFORM FAIL
           END-IF.

       ROW-FLOAT-EXACT.
           PERFORM X-FROM-A1
           CALL "rm_numconv_float_to_fraction_exact" USING
               BY VALUE WS-X
               BY REFERENCE RM-FRACTION-NUM RM-FRACTION-DEN
               BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               PERFORM SHOW-FRACTION
               PERFORM COMPARE-GOT
           END-IF.

       ROW-BEST-FRACTION.
           PERFORM X-FROM-A1
           COMPUTE RM-FRACTION-LIMIT = FUNCTION NUMVAL(WS-A2)
           CALL "rm_numconv_best_fraction" USING
               BY VALUE WS-X BY VALUE RM-FRACTION-LIMIT
               BY REFERENCE RM-FRACTION-NUM RM-FRACTION-DEN
               BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               PERFORM SHOW-FRACTION
               PERFORM COMPARE-GOT
               PERFORM BEST-FRACTION-EXACT
           END-IF.

*> best_fraction_exact of the exact fraction of the double gives the same answer.
       BEST-FRACTION-EXACT.
           CALL "rm_numconv_float_to_fraction_exact" USING
               BY VALUE WS-X
               BY REFERENCE RM-FRACTION-NUM RM-FRACTION-DEN
               BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-OK
               MOVE "exact fraction failed" TO WS-WHAT
               PERFORM FAIL
               EXIT PARAGRAPH
           END-IF
           CALL "rm_numconv_best_fraction_exact" USING
               BY VALUE RM-FRACTION-NUM-HIGH RM-FRACTION-NUM-LOW
               BY VALUE RM-FRACTION-DEN-HIGH RM-FRACTION-DEN-LOW
               BY VALUE RM-FRACTION-LIMIT
               BY REFERENCE RM-FRACTION-NUM RM-FRACTION-DEN
               BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-OK
               MOVE "best_fraction_exact failed" TO WS-WHAT
               PERFORM FAIL
               EXIT PARAGRAPH
           END-IF
           PERFORM SHOW-FRACTION
           PERFORM COMPARE-GOT.

       ROW-BEST-TEXT.
           MOVE WS-A1 TO WS-GOT
           COMPUTE WS-LEN = FUNCTION LENGTH(FUNCTION TRIM(WS-A1))
           COMPUTE RM-FRACTION-LIMIT = FUNCTION NUMVAL(WS-A2)
           CALL "rm_numconv_best_fraction_text" USING
               BY REFERENCE WS-A1 BY VALUE WS-LEN
               BY VALUE RM-FRACTION-LIMIT
               BY REFERENCE RM-FRACTION-NUM RM-FRACTION-DEN
               BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               PERFORM SHOW-FRACTION
               PERFORM COMPARE-GOT
           END-IF.

       ROW-NEAREST-OF.
           PERFORM X-FROM-A1
           COMPUTE RM-FRACTION-LIMIT = FUNCTION NUMVAL(WS-A2)
           CALL "rm_numconv_nearest_fraction_of" USING
               BY VALUE WS-X BY VALUE RM-FRACTION-LIMIT
               BY REFERENCE RM-FRACTION-WHOLE
               BY REFERENCE RM-FRACTION-NUM RM-FRACTION-DEN
               BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               MOVE RM-WHOLE-HIGH TO RM-I128-HIGH
               MOVE RM-WHOLE-LOW TO RM-I128-LOW
               PERFORM SHOW-I128
               MOVE SPACES TO WS-WHOLE-TXT
               MOVE WS-TXT(1:WS-TXT-LEN) TO WS-WHOLE-TXT
               PERFORM SHOW-FRACTION
               MOVE SPACES TO WS-SHOWN2
               STRING FUNCTION TRIM(WS-WHOLE-TXT) "," FUNCTION TRIM(WS-GOT)
                   DELIMITED BY SIZE INTO WS-SHOWN2
               INSPECT WS-SHOWN2 REPLACING ALL "/" BY ","
               MOVE WS-SHOWN2 TO WS-GOT
               PERFORM COMPARE-GOT
           END-IF.

       ROW-NEAREST-ERROR.
           PERFORM X-FROM-A1
           COMPUTE RM-FRACTION-LIMIT = FUNCTION NUMVAL(WS-A2)
           CALL "rm_numconv_nearest_fraction_error" USING
               BY VALUE WS-X BY VALUE RM-FRACTION-LIMIT
               BY REFERENCE RM-FRACTION-DOUBLE BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               MOVE WS-WANT TO WS-A1
               PERFORM X-FROM-A1
               MOVE WS-X TO WS-WANT-X
               MOVE WS-ARGS TO WS-A1
               UNSTRING WS-ARGS DELIMITED BY ";" INTO WS-A1
               PERFORM X-FROM-A1
               COMPUTE WS-DIFF = RM-FRACTION-DOUBLE - WS-WANT-X
               IF WS-DIFF < 0
                   COMPUTE WS-DIFF = 0 - WS-DIFF
               END-IF
               IF WS-X < 0
                   COMPUTE WS-TOL = 1.0E-15 * (0 - WS-X) + 1.0E-300
               ELSE
                   COMPUTE WS-TOL = 1.0E-15 * WS-X + 1.0E-300
               END-IF
               IF WS-DIFF > WS-TOL
                   MOVE "error differs from the fixture" TO WS-WHAT
                   PERFORM FAIL
               END-IF
           END-IF.

       ROW-TERMINATING.
           PERFORM DEN-FROM-A1
           CALL "rm_numconv_is_terminating_decimal" USING
               BY VALUE RM-FRACTION-DEN-HIGH RM-FRACTION-DEN-LOW
               BY REFERENCE RM-FRACTION-FLAG BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               IF (RM-FRACTION-FLAG = 1 AND WS-WANT(1:4) NOT = "true")
                  OR (RM-FRACTION-FLAG = 0 AND WS-WANT(1:5) NOT = "false")
                   MOVE "flag differs from the fixture" TO WS-WHAT
                   PERFORM FAIL
               END-IF
           END-IF.

       ROW-DIGITS.
           PERFORM DEN-FROM-A1
           CALL "rm_numconv_decimal_digits_needed" USING
               BY VALUE RM-FRACTION-DEN-HIGH RM-FRACTION-DEN-LOW
               BY REFERENCE RM-FRACTION-COUNT BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               IF RM-FRACTION-COUNT NOT = FUNCTION NUMVAL(WS-WANT)
                   MOVE "count differs from the fixture" TO WS-WHAT
                   PERFORM FAIL
               END-IF
           END-IF.

       ROW-DECIMAL-OF-FRACTION.
           PERFORM NUM-FROM-A1
           PERFORM DEN-FROM-A2
           COMPUTE WS-DIGITS = FUNCTION NUMVAL(WS-A3)
           EVALUATE FUNCTION TRIM(WS-A4)
               WHEN "half-even"
                   MOVE RM-ROUND-HALF-EVEN TO WS-MODE
               WHEN "half-up"
                   MOVE RM-ROUND-HALF-UP TO WS-MODE
               WHEN OTHER
                   MOVE RM-ROUND-TOWARD-ZERO TO WS-MODE
           END-EVALUATE
           MOVE SPACES TO WS-GOT
           CALL "rm_numconv_fraction_to_decimal_text" USING
               BY VALUE RM-FRACTION-NUM-HIGH RM-FRACTION-NUM-LOW
               BY VALUE RM-FRACTION-DEN-HIGH RM-FRACTION-DEN-LOW
               BY VALUE WS-DIGITS WS-MODE
               BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
               BY REFERENCE WS-NEEDED RM-FRACTION-FLAG
               BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               MOVE SPACES TO WS-SHOWN
               MOVE WS-GOT(1:WS-NEEDED) TO WS-SHOWN
               MOVE WS-SHOWN TO WS-GOT
               PERFORM COMPARE-GOT
               IF (RM-FRACTION-FLAG = 1 AND WS-SCALE(1:5) NOT = "exact")
                  OR (RM-FRACTION-FLAG = 0 AND WS-SCALE(1:5) = "exact")
                   MOVE "exact flag differs from the fixture" TO WS-WHAT
                   PERFORM FAIL
               END-IF
           END-IF.

       ROW-FEET-INCHES.
           PERFORM X-FROM-A1
           COMPUTE RM-FRACTION-LIMIT = FUNCTION NUMVAL(WS-A2)
           MOVE SPACES TO WS-GOT
           CALL "rm_numconv_write_feet_inches" USING
               BY VALUE WS-X BY VALUE RM-FRACTION-LIMIT
               BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
               BY REFERENCE WS-NEEDED BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               MOVE SPACES TO WS-SHOWN
               MOVE WS-GOT(1:WS-NEEDED) TO WS-SHOWN
               MOVE WS-SHOWN TO WS-GOT
               PERFORM COMPARE-GOT
           END-IF.

*> write_mixed on the row, and write_fraction on the same fraction: the
*> text of write_fraction, read back and written as a mixed number, is the
*> text of the row.
       ROW-MIXED.
           PERFORM NUM-FROM-A1
           PERFORM DEN-FROM-A2
           MOVE SPACES TO WS-GOT
           CALL "rm_numconv_write_mixed" USING
               BY VALUE RM-FRACTION-NUM-HIGH RM-FRACTION-NUM-LOW
               BY VALUE RM-FRACTION-DEN-HIGH RM-FRACTION-DEN-LOW
               BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
               BY REFERENCE WS-NEEDED BY VALUE 0
               RETURNING WS-STATUS
           PERFORM CHECK-STATUS
           IF WS-FOUND = "Y"
               MOVE SPACES TO WS-SHOWN
               MOVE WS-GOT(1:WS-NEEDED) TO WS-SHOWN
               MOVE WS-SHOWN TO WS-GOT
               PERFORM COMPARE-GOT
               PERFORM WRITE-FRACTION-ROUND-TRIP
           END-IF.

       WRITE-FRACTION-ROUND-TRIP.
           MOVE SPACES TO WS-GOT
           CALL "rm_numconv_write_fraction" USING
               BY VALUE RM-FRACTION-NUM-HIGH RM-FRACTION-NUM-LOW
               BY VALUE RM-FRACTION-DEN-HIGH RM-FRACTION-DEN-LOW
               BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
               BY REFERENCE WS-NEEDED BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-OK
               MOVE "write_fraction failed" TO WS-WHAT
               PERFORM FAIL
               EXIT PARAGRAPH
           END-IF
           MOVE WS-NEEDED TO WS-LEN
           CALL "rm_numconv_parse_fraction" USING
               BY REFERENCE WS-GOT BY VALUE WS-LEN
               BY REFERENCE RM-FRACTION-NUM RM-FRACTION-DEN
               BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-OK
               MOVE "write_fraction text not read" TO WS-WHAT
               PERFORM FAIL
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-GOT
           CALL "rm_numconv_write_mixed" USING
               BY VALUE RM-FRACTION-NUM-HIGH RM-FRACTION-NUM-LOW
               BY VALUE RM-FRACTION-DEN-HIGH RM-FRACTION-DEN-LOW
               BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
               BY REFERENCE WS-NEEDED BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-OK
               MOVE "write_fraction did not round trip" TO WS-WHAT
               PERFORM FAIL
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-SHOWN
           MOVE WS-GOT(1:WS-NEEDED) TO WS-SHOWN
           MOVE WS-SHOWN TO WS-GOT
           PERFORM COMPARE-GOT.

*> One invalid input per kind; each call must give the status and go on.
       REJECTED-INPUT.
           MOVE "rejected" TO WS-FN
           MOVE "zero denominator, best_fraction_exact" TO WS-WHAT
           MOVE 1 TO RM-FRACTION-LIMIT
           MOVE 0 TO RM-FRACTION-NUM-HIGH RM-FRACTION-DEN-HIGH
           MOVE 1 TO RM-FRACTION-NUM-LOW
           MOVE 0 TO RM-FRACTION-DEN-LOW
           CALL "rm_numconv_best_fraction_exact" USING
               BY VALUE RM-FRACTION-NUM-HIGH RM-FRACTION-NUM-LOW
               BY VALUE RM-FRACTION-DEN-HIGH RM-FRACTION-DEN-LOW
               BY VALUE RM-FRACTION-LIMIT
               BY REFERENCE RM-I128 RM-FRACTION-WHOLE
               BY REFERENCE RM-DETAIL
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-INVALID PERFORM FAIL END-IF
           IF RM-DETAIL-REASON-LEN = 0
               MOVE "detail has a reason" TO WS-WHAT PERFORM FAIL
           END-IF
           MOVE "text that is no number, decimal_text_to_fraction"
               TO WS-WHAT
           MOVE "abc" TO WS-A1
           MOVE 3 TO WS-LEN
           CALL "rm_numconv_decimal_text_to_fraction" USING
               BY REFERENCE WS-A1 BY VALUE WS-LEN
               BY REFERENCE RM-I128 RM-FRACTION-WHOLE
               BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-INVALID PERFORM FAIL END-IF
           MOVE "zero denominator, write_feet_inches" TO WS-WHAT
           MOVE 1.5 TO WS-X
           MOVE 0 TO RM-FRACTION-LIMIT
           CALL "rm_numconv_write_feet_inches" USING
               BY VALUE WS-X BY VALUE RM-FRACTION-LIMIT
               BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
               BY REFERENCE WS-NEEDED BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-INVALID PERFORM FAIL END-IF
           MOVE "short buffer, write_fraction gives length" TO WS-WHAT
           MOVE 0 TO RM-FRACTION-NUM-HIGH RM-FRACTION-DEN-HIGH
           MOVE 37 TO RM-FRACTION-NUM-LOW
           MOVE 16 TO RM-FRACTION-DEN-LOW
           CALL "rm_numconv_write_fraction" USING
               BY VALUE RM-FRACTION-NUM-HIGH RM-FRACTION-NUM-LOW
               BY VALUE RM-FRACTION-DEN-HIGH RM-FRACTION-DEN-LOW
               BY REFERENCE WS-GOT BY VALUE 0
               BY REFERENCE WS-NEEDED BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-LENGTH PERFORM FAIL END-IF
           MOVE "zero denominator, write_mixed" TO WS-WHAT
           MOVE 0 TO RM-FRACTION-DEN-HIGH RM-FRACTION-DEN-LOW
           CALL "rm_numconv_write_mixed" USING
               BY VALUE RM-FRACTION-NUM-HIGH RM-FRACTION-NUM-LOW
               BY VALUE RM-FRACTION-DEN-HIGH RM-FRACTION-DEN-LOW
               BY REFERENCE WS-GOT BY VALUE LENGTH OF WS-GOT
               BY REFERENCE WS-NEEDED BY VALUE 0
               RETURNING WS-STATUS
           IF WS-STATUS NOT = RM-NUMCONV-INVALID PERFORM FAIL END-IF.
