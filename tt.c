#include <cbm.h>
#include <peekpoke.h>

#pragma charmap(147, 147)
#pragma charmap(17, 17)

#define TRUE                1
#define FALSE               0
#define ON                  1
#define OFF                 0
#define CUR_ON              0
#define CUR_OFF             255
#define F7_KEY              136
#define BELL_CHAR           7

#define BAUD_300            6
#define BAUD_1200           8
#define RS                  5
#define MODEM               2
#define CMD                 3

#define BLACK_ON_BLACK      8
#define SCREEN_COLOR        36879UL
#define SPKR_VOL            36878UL
#define SPKR_NOISE          36877UL
#define SPKR_VOICE_3        36876UL

#define RINONE              169
#define INIT                192
#define NO_CHAR             0

#define QUOTE_MODE          212
#define INSERT_MODE         216
#define CURSOR_SWITCH       204
#define CURSOR_COUNTER      205
#define CURSOR_PHASE        207

void print(const char*);
void cursor_on(void);
void cursor_off(void);
void beep(void);

void main(void) {

    char exiting = FALSE;
    char ch;
    char parms[2] = { BAUD_1200, '\0' };

    POKE(SCREEN_COLOR, BLACK_ON_BLACK);

    print("\223\005\010\016\022TANY\222TERM\n\n");

    cbm_open(RS,MODEM,CMD,parms);
    POKE(RINONE,INIT);

    cursor_on();

    do {

        /* XLOCAL */
        ch = cbm_k_getin();
        if (ch == F7_KEY) {
            cursor_off();
            exiting = TRUE;
        } else if (ch != NO_CHAR) {
            cbm_k_ckout(RS);
            cbm_k_bsout(ch);
            cbm_k_clrch();
        }

        /* XREMOTE */
        cbm_k_chkin(RS);
        ch = cbm_k_getin();
        cbm_k_clrch();
        if (ch != NO_CHAR) {
            cursor_off();
            cbm_k_bsout(ch);
            if (ch == BELL_CHAR) {
                beep();
            }
            cursor_on();
        }

    } while(exiting == FALSE);

    cbm_close(RS);

}

void print(const char *str) {
    while (*str) {
        cbm_k_bsout(*str++);
    }
}

void cursor_on(void) {

    POKE(QUOTE_MODE, OFF);
    POKE(INSERT_MODE, OFF);
    POKE(CURSOR_SWITCH, CUR_ON);

}

void cursor_off(void) {

    if (PEEK(CURSOR_SWITCH) == CUR_ON) {
        POKE(CURSOR_COUNTER, 1);
        while (PEEK(CURSOR_PHASE) != 0) {
        }
    }
    POKE(CURSOR_SWITCH, CUR_OFF);

}

void beep(void) {

    volatile int j;

    POKE(SPKR_VOL, 15);
    POKE(SPKR_NOISE, 0);
    POKE(SPKR_VOICE_3, 230);
    for (j=0; j<1000; ++j);
    POKE(SPKR_VOICE_3, 0);
    POKE(SPKR_VOL, 0);

}


