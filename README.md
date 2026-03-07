# FPGA-Based Unidirectional I2C-to-UART Bridge (Verilog RTL)

RTL design, behavioral verification, and Xilinx Artix-7 FPGA implementation of a dedicated hardware-level unidirectional **I2C-to-UART protocol bridge** using an asynchronous Gray-coded FIFO for clock domain crossing (CDC).

## System Architecture

<p align="center">
  <img src="docs/diagrams/system_block_diagram.png" alt="Unidirectional I2C-to-UART Bridge Block Diagram" width="420">
</p>

### Subsystem Block Diagrams

#### Asynchronous FIFO (Cummings CDC Architecture)
16x8 dual-port memory with Gray-coded read/write pointers synchronized via 2-stage flip-flop synchronizers for metastability-safe clock domain crossing.

<p align="center">
  <img src="docs/diagrams/async_fifo_architecture.jpg" alt="Asynchronous FIFO Block Diagram" width="760">
</p>

#### Hardware Button Conditioner & Debouncer
Double-flop synchronizer, 21 ms stability counter (`21'h1FFFFF` at 100 MHz), and rising-edge one-shot pulse generator for physical FPGA push-button validation.

<p align="center">
  <img src="docs/diagrams/button_debouncer_architecture.jpg" alt="Switch Debouncing Block Diagram" width="760">
</p>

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
|   |-- HARDWARE_TEST_GUIDE.md
|   `-- diagrams/             # Architecture block diagrams, board layout & Gantt chart
|-- results/                  # Vivado RTL schematics, waveform, timing, power & utilization
`-- README.md
~~~

## Vivado RTL Elaborated Schematics

### Top-Level Bridge (`top_bridge`)
![Elaborated Top Bridge Schematic](results/elaborated_top_bridge.jpg)

<details>
<summary>View Expanded Sub-Module Schematics (Async FIFO & Button Conditioner)</summary>

#### Expanded Bridge Netlist
![Expanded Design Schematic](results/elaborated_expanded_design.jpg)

#### Asynchronous FIFO (`async_fifo`)
![Elaborated Async FIFO Schematic](results/elaborated_async_fifo.jpg)

#### Button Conditioner (`button_conditioner`)
![Elaborated Button Conditioner Schematic](results/elaborated_button_conditioner.jpg)

</details>

## Verification & FPGA Implementation Results

Synthesized, implemented, and validated in **Xilinx Vivado** on the **Digilent Arty A7-100T** (`xc7a100tcsg324-1`) at **100 MHz** (`10 ns` period).

### Behavioral Simulation (`tb_system.v`)
* External I2C master drives `START` -> Slave Address `0x3C` + Write (`0x78`) -> Payload `0xA5` -> `STOP`.
* `i2c_slave` latches `8'hA5` (`i2c_data_out`) and pulses `i2c_w_en` for one cycle into `async_fifo`.
* `fifo_empty` drops low, prompting `uart_tx` to assert `uart_r_en` and serialize `0xA5` over `o_TX` at 9600 baud.

![Vivado Behavioral Simulation Waveform](results/simulation_waveform.jpg)

### Timing Summary (100 MHz Constraint — All Constraints Met)
| Metric | Value | Failing Endpoints |
| :--- | :---: | :---: |
| Worst Negative Slack (WNS) | `5.543 ns` | 0 / 170 |
| Worst Hold Slack (WHS) | `0.121 ns` | 0 / 170 |
| Worst Pulse Width Slack (WPWS) | `3.750 ns` | 0 / 100 |

![Vivado Timing Summary](results/timing_report.jpg)

### Post-Implementation Resource Utilization
| Resource | Used | Available | Utilization |
| :--- | :---: | :---: | :---: |
| LUT | 66 | 63,400 | 0.10% |
| LUTRAM | 4 | 19,000 | 0.02% |
| Flip-Flops (FF) | 91 | 126,800 | 0.07% |
| I/O | 8 | 210 | 3.81% |

![Vivado Utilization Summary](results/utilization_report.jpg)

### Power Summary (Implemented Netlist)
* **Total On-Chip Power:** `0.099 W` (`0.001 W` dynamic / `0.097 W` device static)
* **Junction Temperature:** `25.4 C` (Thermal Margin: `59.6 C`)

![Vivado Power Report](results/power_report.jpg)

## Hardware Validation & Execution Timeline
* **Hardware Bring-Up:** See [`docs/HARDWARE_TEST_GUIDE.md`](docs/HARDWARE_TEST_GUIDE.md) for Arty A7-100T board programming, COM port setup, and PuTTY 9600-baud verification steps.

<details>
<summary>View Project Execution Gantt Chart</summary>

![Project Gantt Chart](docs/diagrams/project_gantt_chart.png)

</details>

## Team
Department of Electronics and Communication Engineering, B.M.S. College of Engineering (BMSCE), Bengaluru
* **Ajith Kumar G**
* **Akhilesh R**
* **Amit Ravindra Hegde**
* **Charanjeeth N.H.**
* **Guide:** Prof. Suprith Kumar K S
