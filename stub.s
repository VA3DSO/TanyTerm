.export __EXEHDR__ : absolute = 1
.import __STARTUP_RUN__

.segment "EXEHDR"
    .addr   NextLine
    .word   0
    .byte   $9E, "4109", 0
NextLine:
    .word   $0000
