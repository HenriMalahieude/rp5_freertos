#include "FreeRTOS.h"
#include "task.h"
#include "gpio.h"

#define BLINK_STACK_WORDS   512

static StaticTask_t xBlinkTCB;
static StackType_t  uxBlinkStack[ BLINK_STACK_WORDS ];

static void prvBlinkTask( void * pvParameters )
{
    ( void ) pvParameters;

    vGpioSet( 17 );                     /* measurement point B */

    for( ;; )
    {
        vGpioToggle( 17 );
        vTaskDelay( pdMS_TO_TICKS( 500 ) );
    }
}

void main( void )
{
    vGpioInit( 17 );

    xTaskCreateStatic( prvBlinkTask,         /* entry point                   */
                       "blink",              /* name, debug only              */
                       BLINK_STACK_WORDS,    /* stack depth in StackType_t    */
                       NULL,                 /* parameter                     */
                       2,                    /* priority, 0 = idle            */
                       uxBlinkStack,         /* your stack buffer             */
                       &xBlinkTCB );         /* your TCB buffer               */

    vTaskStartScheduler();

    for( ;; );                               /* unreachable */
}
