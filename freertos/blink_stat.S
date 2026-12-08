//Stolen from bare_metal

/// For the status led
#define GIO_AON    0x107D517C00
#define GIO_ODEN   0x00
#define GIO_DATA   0x04
#define GIO_IODIR  0x08
#define ACT        9

// blinks the 'stat' led (otherwise known as ACT by the system)
//        the 'stat' led doesn't require RP1/PCIe to be initialized
// in      = {w9: blink count}
// out     = {}
// clobber = {x9-x13}
.section .text
.global blink_status
.type blink_status, %function
blink_status:
    //Init
    ldr x10, =GIO_AON
    mov w11, #(1 << ACT)

    ldr w12, [x10, #GIO_ODEN]
    bic w12, w12, w11           //open-drain disable
    str w12, [x10, #GIO_ODEN]

    ldr w12, [x10, #GIO_IODIR]
    bic w12, w12, w11           //0 = output direction
    str w12, [x10, #GIO_IODIR]

1:  ldr w12, [x10, #GIO_DATA]
    orr w12, w12, w11           //disable LED
    str w12, [x10, #GIO_DATA]

    ldr x13, =0x200000
2:  subs x13, x13, #1
    b.ne 2b                     //off-duration delay

    ldr w12, [x10, #GIO_DATA]
    bic w12, w12, w11           //active-low LED (enable)
    str w12, [x10, #GIO_DATA]

    ldr x13, =0x200000
3:  subs x13, x13, #1
    b.ne 3b                     //on-duration delay

    //Have we completed the count?
    subs w9, w9, #1
    b.ne 1b

    ldr x13, =0x800000
4:  subs x13, x13, #1
    b.ne 4b                     //longer pause for if this is called again
    ret

.size blink_status, .-blink_status

//For free rtos
.global vAssertBlink
.type vAssertBlink, %function
vAssertBlink:
    mov w9, #3
    bl  blink_status
    b   vAssertBlink
.size vAssertBlink, .-vAssertBlink

.global vBlink
.type vBlink, %function
vBlink:
    mov w9, w0
    b   blink_status        /* tail call; its ret goes to our caller */
.size vBlink, .-vBlink
