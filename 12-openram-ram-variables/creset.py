"""Pulse CRESET_N of the T20 through FT2232H channel A so the FPGA reloads from SPI flash.

Board ECB_T8_T113 gen1: ADBUS4 -> U6 -> T8_RESET (pin 35), ADBUS7 = FT_SPI_ENA (U6 OE, active low).
Needed after power-up because CRESET_N rises before +1V2 is stable (Trion DS p51).

The release sequence is the one verified on the bench (2026-11-22): with U6 on and SS driven high,
CRESET/HOLD are turned into FTDI inputs, then U6 is turned off and the FTDI is closed.
Other orders tried (release by driving CRESET high, or by U6 off with the FTDI still open) left CDONE low.

Run: ~/work/CAD/efinity/2024.2/bin/python3 -I creset.py
"""

import time

from pyftdi.spi import SpiController

URL = 'ftdi://0x0403:0x6010/1'
CRESET, CDONE, HOLD, OE = 1 << 4, 1 << 5, 1 << 6, 1 << 7


def open_gpio():
    spi = SpiController(cs_count=1)
    spi.configure(URL, frequency=1e6)
    gpio = spi.get_gpio()
    gpio.set_direction(CRESET | CDONE | HOLD | OE, CRESET | HOLD | OE)
    return spi, gpio


spi, gpio = open_gpio()
gpio.write(CRESET | HOLD | OE)                   # U6 off
gpio.write(HOLD | OE)                            # CRESET low on FTDI side
gpio.write(HOLD)                                 # U6 on: CRESET_N low, FPGA held in reset
time.sleep(0.01)
gpio.set_direction(CRESET | CDONE | HOLD | OE, OE)
gpio.write(OE)                                   # U6 off: R23 pulls CRESET_N high, configuration starts
spi.terminate()

time.sleep(2)
spi, gpio = open_gpio()
gpio.write(CRESET | HOLD | OE)
gpio.write(CRESET | HOLD)                        # U6 on for a few ms to read CDONE
cdone = bool(gpio.read() & CDONE)
gpio.write(CRESET | HOLD | OE)
spi.terminate()
print('CDONE', 'OK' if cdone else 'LOW (not configured)')
