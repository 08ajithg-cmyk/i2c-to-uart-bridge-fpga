# Arty A7-100T Hardware Bring-Up & Validation Guide

Target Board: **Digilent Arty A7-100T** (`xc7a100tcsg324-1`)

<p align="center">
  <img src="diagrams/arty_a7_100t_board.jpg" alt="Digilent Arty A7-100T Board Callout" width="760">
</p>

## 1. Program the FPGA
1. Connect the Arty A7-100T to your PC via the Micro-USB port (shared JTAG + FT2232HQ USB-UART bridge).
2. Ensure jumper **JP2 (`CK_RST`)** (callout 13) is not shorted.
3. In Xilinx Vivado, synthesize, implement, and generate bitstream for `rtl/top_bridge.v` with `constraints/arty_a7_100t.xdc`.
4. Open **Hardware Manager** -> **Open Target** -> **Auto Connect** -> **Program Device** (`top_bridge.bit`).
5. Confirm the green **DONE** LED (callout 1) lights up on the board.

## 2. Configure Serial Terminal (PuTTY / Tera Term)
1. Open **Device Manager** -> **Ports (COM & LPT)** and note the `USB Serial Port (COMx)` number.
2. Open PuTTY, select **Serial**, enter your `COMx` port, set speed to **9600** (8N1, no flow control), and click **Open**.

## 3. Physical Switch Validation
In `rtl/top_bridge.v`, the 4 slide switches (`sw[3:0]`) are mapped to printable ASCII characters:

~~~verilog
wire [7:0] switch_data = 8'h41 + sw; // Base 0x41 ('A')
~~~

| `sw[3:0]` | Decimal | Byte Sent | Terminal Output |
| :---: | :---: | :---: | :---: |
| `0000` | 0 | `0x41` (65) | `A` |
| `0001` | 1 | `0x42` (66) | `B` |
| `0010` | 2 | `0x43` (67) | `C` |
| `1111` | 15 | `0x50` (80) | `P` |

* **BTN0 (`D9`)**: Active-high reset.
* **BTN1 (`C9`)**: Debounced one-shot trigger (21 ms debounce window) that pushes `switch_data` into the asynchronous FIFO and initiates a 9600-baud UART frame on `o_TX` (`D10`).

### Alternative Test Modes
* **Numeric ASCII (`0`–`?`)**: Set `switch_data = 8'h30 + sw;` (`0000` -> `'0'`, `1001` -> `'9'`, `1111` -> `'?'`).
* **Simulation Payload Match (`0xA5`)**: Set `switch_data = (sw == 4'b1111) ? 8'hA5 : (8'h30 + sw);` to inject `0xA5` when all switches are high.
