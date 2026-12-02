# DEC VT52 for MiSTang

An 80 × 24 serial video terminal for the Sipeed Tang Nano 20K. Send text to the board over its USB-UART bridge at **115200 baud, 8N1**, with flow control disabled. The FPGA displays green characters on a 720 × 480 progressive digital video output through the HDMI connector. Screen RAM and the character ROM are on chip.

## Using the terminal

Copy the release archive's `MiSTang` directory to the root of the launcher SD card and select **DEC VT52**. The first screen is blank with a blinking cursor. Send the following bytes from a host serial application for a quick check.

```python
import serial
with serial.Serial("/dev/ttyUSB1", 115200, timeout=1) as port:
    port.write(b"\x1bHHello, VT52!\r\n\x1bZ")
    assert port.read(3) == b"\x1b/K"
```

Select your board's serial device in place of `/dev/ttyUSB1`. The core accepts printable ASCII, CR, LF, BS, TAB, ESC A/B/C/D/H/I/J/K, direct cursor addressing (ESC Y, row + 32, column + 32), and identification (ESC Z). A PS/2 keyboard connects through a **3.3 V-compatible interface** on package pins 25 (clock) and 26 (data), with a shared ground. Keyboard characters echo locally and transmit to the host. Hold both onboard buttons for about 1.2 seconds to request a return to the launcher.

## Build and verification

With OSS CAD Suite on PATH, run `./test.sh` and `./build.sh`. Alternatively set `TOOLS` to the suite directory. The build targets GW2AR-LV18QN88C8/I7 and generates `build/vt52.fs` plus the SD files under `build/MiSTang/cores/`. The simulation drives the serial and PS/2 pins, checks character memory after cursor, erase and scroll commands, samples glyph pixels, decodes keyboard TX and checks the identification reply. The board and physical HDMI link await verification.

## Sources

Terminal command handling, serial and keyboard RTL, the keymap and VT52 glyphs come from Fred Van Eijk's [VT52_MiSTer](https://github.com/MiSTer-devel/VT52_MiSTer/tree/321e2d3bd68063ebccd5f20349f693dd9d12f05a). This port adds a rotating screen buffer, a synchronous glyph pipeline, board integration and the serial identification response. Upstream's notice is in LICENSE.

The HDMI encoder and Gowin serializer come via [MiSTang Pong](https://github.com/MiSTang-FPGA/mistang-core-pong/tree/47480ca9ade64c4c3983b248ae14fb92784e131b), based on [hdl-util/hdmi](https://github.com/hdl-util/hdmi). Its license notices are under rtl/hdmi. The launcher return logic and SD packager come from [MiSTang](https://github.com/MiSTang-FPGA/MiSTang/tree/d27d3a943831a9d4e632964f0849e2734b63fcc8).
