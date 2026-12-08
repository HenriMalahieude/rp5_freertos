#include <stdint.h>
#include "FreeRTOS.h"
#include "task.h"

/* GIC-400 on BCM2712, from bcm2712-rpi-5-b.dtb:
   soc@107c000000 maps child 0x0 -> parent 0x10_00000000,
   gic reg = <7fff9000 1000  7fffa000 2000> */
#define GICD_BASE        0x107FFF9000ULL
#define GICC_BASE        0x107FFFA000ULL

#define GICD_CTLR        ( *( volatile uint32_t * ) ( GICD_BASE + 0x000 ) )
#define GICD_ISENABLER0  ( *( volatile uint32_t * ) ( GICD_BASE + 0x100 ) )
#define GICD_IPRIORITYR  (  ( volatile uint8_t  * ) ( GICD_BASE + 0x400 ) )

#define GICC_CTLR        ( *( volatile uint32_t * ) ( GICC_BASE + 0x000 ) )
#define GICC_PMR         ( *( volatile uint32_t * ) ( GICC_BASE + 0x004 ) )
#define GICC_BPR         ( *( volatile uint32_t * ) ( GICC_BASE + 0x008 ) )

/* EL1 non-secure physical timer. The DTB's arm,armv8-timer lists
   PPI 14 for it; PPIs start at INTID 16, so 16 + 14 = 30. */
#define TIMER_INTID      30

/* portLOWEST_USABLE_INTERRUPT_PRIORITY << portPRIORITY_SHIFT = 30 << 3.
   FreeRTOS_Tick_Handler asserts the running priority is exactly this. */
#define TIMER_PRIORITY   0xE0

static uint64_t ullTicksPerInterrupt;

void vConfigureTickInterrupt( void )
{
    /* --- Distributor --- */
    GICD_CTLR = 1;                                   /* forward interrupts   */
    GICD_IPRIORITYR[ TIMER_INTID ] = TIMER_PRIORITY; /* byte-addressable     */
    GICD_ISENABLER0 = ( 1UL << TIMER_INTID );        /* unmask PPI 30        */

    /* --- CPU interface --- */
    //GICC_BPR  = 2;      /* <= portMAX_BINARY_POINT_VALUE; GIC-400 resets to 3 */
    GICC_PMR  = 0xFF;   /* accept all priorities; the port narrows this later */
    GICC_CTLR = 1;      /* enable signalling to this core                     */

    /* --- Generic timer --- */
    __asm volatile ( "mrs %0, cntfrq_el0" : "=r" ( ullTicksPerInterrupt ) );
    ullTicksPerInterrupt /= configTICK_RATE_HZ;

    __asm volatile ( "msr cntp_tval_el0, %0" :: "r" ( ullTicksPerInterrupt ) );
    __asm volatile ( "msr cntp_ctl_el0, %0" :: "r" ( 1UL ) );  /* ENABLE, !IMASK */
    __asm volatile ( "isb" );
}

void vClearTickInterrupt( void )
{
    /* The generic timer asserts its output continuously once the compare
       point has passed — there is no "pending" bit to clear. Re-arming TVAL
       pushes the compare forward, which is what deasserts the line. */
    __asm volatile ( "msr cntp_tval_el0, %0" :: "r" ( ullTicksPerInterrupt ) );
    __asm volatile ( "isb" );
}

void vApplicationIRQHandler( uint32_t ulICCIAR )
{
    uint32_t ulInterruptID = ulICCIAR & 0x3FFUL;   /* low 10 bits are the INTID */

    if( ulInterruptID == TIMER_INTID )
    {
        FreeRTOS_Tick_Handler();
    }
}
