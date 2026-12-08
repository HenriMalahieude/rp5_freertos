#ifndef FREERTOS_CONFIG_H
#define FREERTOS_CONFIG_H


/* --- Scheduler --- */
#define configUSE_PREEMPTION                    1
#define configUSE_PORT_OPTIMISED_TASK_SELECTION 0
#define configTICK_RATE_HZ                      1000
#define configMAX_PRIORITIES                    5
#define configMINIMAL_STACK_SIZE                512   /* StackType_t units = 8 bytes */
#define configMAX_TASK_NAME_LEN                 8
#define configIDLE_SHOULD_YIELD                 1
#define configTICK_TYPE_WIDTH_IN_BITS   TICK_TYPE_WIDTH_64_BITS
#define INCLUDE_vTaskDelay              1

/* --- Memory: static only, so no heap_4.c and no malloc on the boot path --- */
#define configSUPPORT_STATIC_ALLOCATION         1
#define configSUPPORT_DYNAMIC_ALLOCATION        0
#define configKERNEL_PROVIDED_STATIC_MEMORY     1

/* --- Off, so timers.c / event_groups.c / stream_buffer.c need not compile --- */
#define configUSE_TIMERS                        0
#define configUSE_MUTEXES                       0
#define configUSE_COUNTING_SEMAPHORES           0
#define configUSE_IDLE_HOOK                     0
#define configUSE_TICK_HOOK                     0
#define configCHECK_FOR_STACK_OVERFLOW          0

/* --- Port: GIC-400 --- */
#define configINTERRUPT_CONTROLLER_BASE_ADDRESS         0x107FFF9000ULL
#define configINTERRUPT_CONTROLLER_CPU_INTERFACE_OFFSET 0x1000
#define configUNIQUE_INTERRUPT_PRIORITIES               16
#define configMAX_API_CALL_INTERRUPT_PRIORITY           10

/* --- Port: tick source, implemented in irq.c --- */
#ifndef __ASSEMBLER__
    void vConfigureTickInterrupt( void );
    void vClearTickInterrupt( void );
#endif
#define configSETUP_TICK_INTERRUPT()    vConfigureTickInterrupt()
#define configCLEAR_TICK_INTERRUPT()    vClearTickInterrupt()

/* --- Keep ON during bring-up --- */
//#ifndef __ASSEMBLER__
//    void vAssertBlink( void );
//#endif
//#define configASSERT( x )   if( ( x ) == 0 ) { vAssertBlink(); }
#ifndef __ASSEMBLER__
    void vAssertLine( unsigned long ulLine );
#endif
#define configASSERT( x )   if( ( x ) == 0 ) { vAssertLine( __LINE__ ); }

#endif /* FREERTOS_CONFIG_H */
