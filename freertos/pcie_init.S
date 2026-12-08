// Claude wrote the code below, pulled in from bare_metal //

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
.section .text
.global pcie_init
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
