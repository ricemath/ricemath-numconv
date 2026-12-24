      * struct RmDetail (56 bytes). The FILLER is the C padding after kind.
       01  RM-DETAIL.
           05  RM-DETAIL-KIND          BINARY-LONG.
           05  FILLER                  PIC X(4).
           05  RM-DETAIL-ARGUMENT      USAGE POINTER.
           05  RM-DETAIL-ARGUMENT-LEN  BINARY-C-LONG UNSIGNED.
           05  RM-DETAIL-REASON        USAGE POINTER.
           05  RM-DETAIL-REASON-LEN    BINARY-C-LONG UNSIGNED.
           05  RM-DETAIL-EXPECTED      BINARY-C-LONG UNSIGNED.
           05  RM-DETAIL-FOUND         BINARY-C-LONG UNSIGNED.
