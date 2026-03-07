# FPGA-Based Unidirectional I2C-to-UART Bridge (Verilog RTL)

RTL design, behavioral verification, and Xilinx Artix-7 FPGA implementation of a dedicated hardware-level unidirectional **I2C-to-UART protocol bridge** using an asynchronous Gray-coded FIFO for clock domain crossing (CDC).

## Architecture Overview

~~~text
External I2C Master
       |  (SDA, SCL)
       v
+---------------------+
|   I2C Slave Unit    |  100 MHz oversampling, START/STOP & 7-bit address (0x3C) decode
+----------+----------+
           |  8-bit parallel data + w_en
           v
+---------------------+
|  Asynchronous FIFO  |  16x8 dual-port memory, Gray-coded pointers, 2-FF CDC sync
+----------+----------+
           |  8-bit parallel data + r_en / r_empty
           v
+---------------------+
|  UART Transmitter   |  9600 baud (8N1) serializer, FSM-controlled framing
+----------+----------+
           |  o_TX
           v
   External UART Host
~~~

## Repository Structure

~~~text
i2c-to-uart-bridge-fpga/
|-- rtl/
|   |-- i2c_slave.v           # Oversampled I2C slave receiver (MY_ADDR = 7'h3C)
|   |-- async_fifo.v          # Parameterized Gray-coded asynchronous FIFO (16x8)
|   |-- uart_tx.v             # Parameterized UART transmitter (9600 baud @ 100 MHz)
|   |-- button_conditioner.v  # 2-FF sync + 21 ms debouncer + one-shot edge detector
|   |-- system_top.v          # Full I2C -> FIFO -> UART top module (simulation)
|   `-- top_bridge.v          # Arty A7-100T board wrapper (switches + button -> FIFO -> UART)
|-- tb/
|   |-- i2c_slave_tb.v        # Unit testbench for I2C address/data reception & ACK
|   |-- async_fifo_tb.v       # Dual-clock (25 MHz / 100 MHz) FIFO CDC testbench
|   |-- uart_tx_tb.v          # Unit testbench for UART framing & FIFO handshaking
|   `-- tb_system.v           # End-to-end I2C (0x78, 0xA5) -> FIFO -> UART simulation
|-- constraints/
|   `-- arty_a7_100t.xdc      # Pin and clock constraints for xc7a100tcsg324-1
|-- docs/
|   `-- HARDWARE_TEST_GUIDE.md
`-- README.md
~~~

## Verification & FPGA Implementation Results

Synthesized, implemented, and validated in **Xilinx Vivado** on the **Digilent Arty A7-100T** (`xc7a100tcsg324-1`) at **100 MHz** (`10 ns` period).

### Behavioral Simulation (`tb_system.v`)
* External I2C master sends `START` -> Slave Address `0x3C` + Write (`0x78`) -> Payload `0xA5` -> `STOP`.
* `i2c_slave` latches `8'hA5` and asserts a single-cycle `i2c_w_en` pulse into `async_fifo`.
* `fifo_empty` de-asserts, triggering `uart_tx` to assert `uart_r_en` and serialize `0xA5` over `o_TX` at 9600 baud.

### Post-Implementation Resource Utilization
| Resource | Used | Available | Utilization |
| :--- | :---: | :---: | :---: |
| LUT | 66 | 63,400 | 0.10% |
| LUTRAM | 4 | 19,000 | 0.02% |
| Flip-Flops (FF) | 91 | 126,800 | 0.07% |
| I/O | 8 | 210 | 3.81% |

### Timing Summary (100 MHz Constraint — All Constraints Met)
| Metric | Value | Failing Endpoints |
| :--- | :---: | :---: |
| Worst Negative Slack (WNS) | `5.543 ns` | 0 / 170 |
| Worst Hold Slack (WHS) | `0.121 ns` | 0 / 170 |
| Worst Pulse Width Slack (WPWS) | `3.750 ns` | 0 / 100 |

### Power Summary (Implemented Netlist)
* **Total On-Chip Power:** `0.099 W` (`0.001 W` dynamic / `0.097 W` device static)
* **Junction Temperature:** `25.4 C` (Thermal Margin: `59.6 C`)

## Hardware Validation
See [`docs/HARDWARE_TEST_GUIDE.md`](docs/HARDWARE_TEST_GUIDE.md) for Vivado bitstream programming, COM port setup, and PuTTY 9600-baud validation steps on the Arty A7-100T.

## Team
Department of Electronics and Communication Engineering, B.M.S. College of Engineering (BMSCE), Bengaluru
* **Ajith Kumar G**
* **Akhilesh R**
* **Amit Ravindra Hegde**
* **Charanjeeth N.H.**
* **Guide:** Prof. Suprith Kumar K S
