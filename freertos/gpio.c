#include <stdint.h>
#include "gpio.h"

#define IO_BANK0    0x1F000D0000ULL
#define SYS_RIO0    0x1F000E0000ULL
#define PADS_BANK0  0x1F000F0000ULL

#define XOR_OFFSET  0x1000
#define SET_OFFSET  0x2000
#define CLR_OFFSET  0x3000

#define RIO_OUT     0x00
#define RIO_OE      0x04

#define REG( a )    ( *( volatile uint32_t * ) ( a ) )

void vGpioInit( unsigned int uPin )
{
    REG( PADS_BANK0 + 0x04 + ( uPin * 4 ) ) = 0x10;        /* 4mA, IE=0, OD=0   */
    REG( IO_BANK0   + 0x04 + ( uPin * 8 ) ) = 5;           /* FUNCSEL 5 sys_rio */
    REG( SYS_RIO0 + SET_OFFSET + RIO_OE )   = 1UL << uPin; /* output enable     */
}

void vGpioSet( unsigned int uPin )    { REG( SYS_RIO0 + SET_OFFSET + RIO_OUT ) = 1UL << uPin; }
void vGpioClear( unsigned int uPin )  { REG( SYS_RIO0 + CLR_OFFSET + RIO_OUT ) = 1UL << uPin; }
void vGpioToggle( unsigned int uPin ) { REG( SYS_RIO0 + XOR_OFFSET + RIO_OUT ) = 1UL << uPin; }
