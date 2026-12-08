#include <stddef.h>
#include "gpio.h"

void* memset( void *pvD, int iC, size_t xN ) {
    unsigned char *p = pvD;
    while( xN-- ) *p++ = (unsigned char) iC;
    return pvD;
}

static void prvSpin( unsigned long ulCount )
{
    while( ulCount-- ) { __asm volatile ( "nop" ); }
}

void vAssertLine( unsigned long ulLine )
{
    __asm volatile ( "msr daifset, #3" ::: "memory" );   /* nothing else runs */

    for( ;; )
    {
        unsigned long ulDiv = 10000;

        while( ulDiv != 0 )
        {
            unsigned long ulDigit = ( ulLine / ulDiv ) % 10;
            unsigned long i;

            for( i = 0; i <= ulDigit; i++ )   /* digit+1 pulses, so 0 is readable */
            {
                vGpioSet( 17 );
                prvSpin( 20000 );
                vGpioClear( 17 );
                prvSpin( 20000 );
            }

            prvSpin( 400000 );                /* gap between digits */
            ulDiv /= 10;
        }

        prvSpin( 2000000 );                   /* gap before repeating */
    }
}
