# Raspberry Pi 5 Firmware and Operating System repo

Just an exploration of bare metal and operating system programming for the Raspberry Pi 5.
I'm doing this to find the amount of time it takes between power-on and first I/O operation
using LEDs and a Saleae usb oscilloscope.

## Baremetal Timing

|PS Negotation| HDMI Init | UART | CPU HZ | Time to First GPIO | Time from First to All GPIO |
| --- | --- | --- | --- | --- | ---|
| Yes | Yes | Yes | 2400 MHz | 5.89220636s | +11.42us |
| Yes | Yes | Yes | 1500 MHz | 6.05930712s | +14.26us |
| Yes | Yes | No  | 2400 MHz | 5.50248344s | +11.78us |
| Yes | Yes | No  | 1500 MHz | 5.65575514s | +14.68us |
| No  | No  | No  | 2400 MHz | 5.43644818s | +09.82us |
| No  | No  | No  | 1500 MHz | 5.44901964s | +09.52us |

Power Supply negotiation across the USB-C interface, the HDMI initialization, network boot search, and I2C camera probe seems to cost 0.06-0.25s.
UART initialization seems to cost 0.4-0.6s.
Reducing the clock rate to 1.5 GHz costs 0.01-0.16s for the boot time.

If I could access the EEPROM Bootloader I could maybe decrease that to 3s total?
This is according to Claude, though, so take that for what you will.

Gif of the boot up operations, with stat LED blinking (total 10-15s):
![Bare Metal Boot Up](imgs/bare_metal.gif)

## How to Build

1. `make [bare_metal|free_rtos]`
2. Copy the `_build` folder contents to your SD card for the raspberry pi to boot from

Note:
I would work by initializing the SD Card with Raspberry Pi OS, and then replacing all the boot up code with my own contents of `_build` while keeping all the device trees.
I may have forgotten some device trees and overlays in my firmware folder.

## AI Disclosure
Some of this code has been written with the help of AI (specifically Claude).
While I prefer to write the code myself, and even in the worst case scenario copy it line by line from the AI,
some code is tedious to write (especially the assembly).

## Nice Links:
1. [GPIO Pinout and Config Variables](https://www.raspberrypi.com/documentation/computers/raspberry-pi.html)
2. [config.txt documentation](https://www.raspberrypi.com/documentation/computers/config_txt.html)
