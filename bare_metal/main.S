//Global defines

/// For the start blinking code
#define GPIO_BASE 16

#define IO_BANK0   0x1F000D0000
#define SYS_RIO0   0x1F000E0000
#define PADS_BANK0 0x1F000F0000

#define XOR_OFFSET 0x1000
#define SET_OFFSET 0x2000
#define CLR_OFFSET 0x3000

#define RIO_OUT 0x00
#define RIO_OE  0x04

/// For the status led
#define GIO_AON    0x107D517C00
#define GIO_ODEN   0x00
#define GIO_DATA   0x04
#define GIO_IODIR  0x08
#define ACT        9

//The normal code that all cores will run
.section .text
.type _start, %function
.global _start
_start:
    //0. Cores 0-3 each get their own gpio pin 0-3
    mrs x1, mpidr_el1
    ubfx w1, w1, #8, #8 //Extract CPU_ID

    add w1, w1, #GPIO_BASE //GPIO_PINS 16, 17, 18, 19, per core
    mov w0, #1
    lsl w2, w0, w1 //(1 << GPIO_PIN)

//We have powered on
    cmp w1, #GPIO_BASE
    b.ne 1f
    //mov w9, #1
    //bl blink_status
    bl pcie_init
1:

    //1. Pad control: DRIVE=4mA, IE=0, OD=0, no pulls
    ldr x0, =(PADS_BANK0 + 0x04)
    mov x4, #4
    mul x3, x1, x4 //GPIO_PIN * 4
    add x0, x0, x3

    mov w4, #0x10
    str w4, [x0]

    //2. Function select: FUNCSEL=5 (sys_rio), all overrides cleared
    ldr x0, =(IO_BANK0 + 0x04)
    mov x4, #8
    mul x3, x1, x4 //GPIO_PIN * 8
    add x0, x0, x3

    mov w4, #5
    str w4, [x0]

    //3. Enable output driver (pin now drives low)
    ldr x0, =(SYS_RIO0 + SET_OFFSET + RIO_OE)
    str w2, [x0]

    //4. Drive high, signal boot
    ldr x0, =(SYS_RIO0 + SET_OFFSET + RIO_OUT)
    str w2, [x0]

//We are about to wake the other cores up
//    cmp w1, #GPIO_BASE
//    b.ne 1f
//    mov w9, #2
//    bl blink_status
//1:

    //4a. Wake up all the other cores
    cmp w1, #GPIO_BASE
    b.ne 1f
    bl core_poke
1:

    //5. loop forever
    ldr x0, =(SYS_RIO0 + XOR_OFFSET + RIO_OUT)

loop:
    str w2, [x0]
    ldr x3, =0x100000
2:  subs x3, x3, #1
    b.ne 2b
    b loop

.size _start, .-_start

//Code for core 0 to wake up core 1-3
.type core_poke, %function
core_poke:
    //Init
    mov x19, #1
    mov x20, x1
    mov x21, x2
    mov x22, x3

    //Send poke
1:  mov w0, #0x0003
    movk w0, #0xC400, lsl #16
    lsl x1, x19, #8 //which core to wake
    adr x2, _start  //send them to _start
    mov x3, #0      //their context (sent to x0) is 0
    smc #0          //poke the core
    add w19, w19, #1
    cmp w19, #4
    b.lt 1b

    mov x1, x20
    mov x2, x21
    mov x3, x22
    ret
.size core_poke, .-core_poke

// blinks the 'stat' led (otherwise known as ACT by the system)
//        the 'stat' led doesn't require RP1/PCIe to be initialized
// in      = {w9: blink count}
// out     = {}
// clobber = {x9-x13}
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

// Claude wrote the code below //

/// For bringing RP1's PCIe link into the ARM's address map
#define PCIE_RC         0x1000120000    // root complex RP1 hangs off
#define PCIE_MISC_OFF   0x4000          // MISC register block
#define PCIE_ECFG_OFF   0x8000          // downstream config window

/// MISC block, relative to PCIE_RC + PCIE_MISC_OFF
#define MEM_WIN0_LO         0x00C
#define MEM_WIN0_HI         0x010
#define MEM_WIN0_BASE_LIMIT 0x070
#define MEM_WIN0_BASE_HI    0x080
#define MEM_WIN0_LIMIT_HI   0x084

/// PCI config space. The root port's own config is at PCIE_RC + 0;
/// RP1's is at PCIE_RC + PCIE_ECFG_OFF once ECFG_INDEX selects it.
#define CFG_COMMAND         0x04
#define CFG_BAR0            0x10
#define CFG_BAR1            0x14
#define CFG_BAR2            0x18
#define BRG_BUS_NUMBERS     0x18        // bridge header, not a BAR
#define BRG_MEM_BASE_LIMIT  0x20
#define ECFG_INDEX          0x1000      // relative to the ECFG window

// Brings the ARM-side view of RP1 online.
//        The firmware already trains the link -- SerDes powered, PERST#
//        deasserted, DL_ACTIVE and PHYLINKUP both set -- so this only
//        programs the CPU->PCIe window and the BARs. Values are the ones
//        Linux uses, read back from a working boot.
// in      = {}
// out     = {}
// clobber = {x5-x7, x15}
// note    = core 0 only, and before any 0x1F......... access
.type pcie_init, %function
pcie_init:
    ldr x5, =PCIE_RC                        //root port config space
    ldr x6, =(PCIE_RC + PCIE_MISC_OFF)      //MISC block
    ldr x7, =(PCIE_RC + PCIE_ECFG_OFF)      //downstream config window

    //1. Bridge bus numbers: primary 0, secondary 1, subordinate 1.
    //   Must precede any config access to RP1, which lives on bus 1.
    movz w15, #0x0100
    movk w15, #0x0001, lsl #16              //0x00010100
    str  w15, [x5, #BRG_BUS_NUMBERS]

    //2. Outbound window: CPU 0x1F00000000-0x1FFFFFFFFF -> PCI 0x0
    str  wzr, [x6, #MEM_WIN0_LO]            //PCI-side base, low
    str  wzr, [x6, #MEM_WIN0_HI]            //PCI-side base, high

    movz w15, #0xFFF0, lsl #16              //0xFFF00000
    str  w15, [x6, #MEM_WIN0_BASE_LIMIT]

    mov  w15, #0x1F
    str  w15, [x6, #MEM_WIN0_BASE_HI]
    str  w15, [x6, #MEM_WIN0_LIMIT_HI]

    //3. Bridge forwards PCI 0x00000000-0x004FFFFF downstream
    movz w15, #0x0040, lsl #16              //0x00400000
    str  w15, [x5, #BRG_MEM_BASE_LIMIT]

    //4. Root port: memory space + bus master on, INTx off
    mov  w15, #0x0406
    str  w15, [x5, #CFG_COMMAND]

    //5. Point the config window at RP1: bus 1, device 0, function 0
    movz w15, #0x0010, lsl #16              //bus 1 << 20
    str  w15, [x7, #ECFG_INDEX]

    //6. RP1's BARs, matching Linux's assignment
    movz w15, #0x0041, lsl #16              //0x00410000, 16K
    str  w15, [x7, #CFG_BAR0]
    str  wzr, [x7, #CFG_BAR1]               //0x00000000, 4M peripherals
    movz w15, #0x0040, lsl #16              //0x00400000, 64K SRAM
    str  w15, [x7, #CFG_BAR2]

    //7. RP1: memory space + bus master on, INTx off
    mov  w15, #0x0406
    str  w15, [x7, #CFG_COMMAND]

    //8. Everything retired before the first RP1 access
    dsb sy
    ret
.size pcie_init, .-pcie_init
