# Optimized 16-bit Vedic ALU | FPGA Implementation

**Verilog HDL · Digital Design · Vedic Mathematics · Xilinx Vivado**

A configurable arithmetic logic unit (ALU) that explores the application of Vedic mathematics-inspired arithmetic structures to digital hardware. The design supports 4-bit, 8-bit and 16-bit unsigned operands through a common interface, with a 32-bit result bus and a registered timing wrapper for FPGA performance evaluation.

[IEEE Xplore publication](https://ieeexplore.ieee.org/document/11683082) · [RTL source](rtl/) · [Timing constraints](constraints/) · [Full RTL schematic](docs/vedic_alu_schematic.pdf)

## 1. Motivation

Arithmetic units are central to processors, embedded systems and digital signal processing. This project investigates whether alternative arithmetic structures can reduce the estimated critical-path delay of an ALU, while examining the associated hardware resource trade-offs. The aim is not simply to implement arithmetic operations, but to compare architectures under a consistent FPGA design flow.

## 2. Key features

- Configurable 4-, 8- and 16-bit unsigned arithmetic and logic.
- Fourteen implemented operation codes, including multiplication and division.
- Hierarchical Urdhva-Tiryagbhyam-inspired multiplier built from smaller partial-product blocks.
- Explicit half-adder and full-adder logic, ripple-carry addition and complement-based subtraction.
- Paravartya-inspired unrolled restoring division with quotient and remainder outputs.
- Overflow/borrow indication, zero flag and valid signal.
- Separate registered timing wrapper and 100 ns (10 MHz) clock constraint.

## 3. Architecture

```mermaid
flowchart TD
    A[Registered operands and control] --> B[Width masking]
    B --> C[Addition and subtraction]
    B --> D[Hierarchical multiplier]
    B --> E[Restoring divider]
    B --> F[Logic and shifts]
    C --> G[Opcode selection and flags]
    D --> G
    E --> G
    F --> G
    G --> H[Registered result and status]
```

The ALU core is combinational. The timing wrapper captures inputs on a rising clock edge and captures the corresponding ALU outputs on the following rising edge. This creates a register-to-register timing path through the arithmetic datapath. The core's `clk` port is retained for interface compatibility.

### Vivado RTL schematic

<p align="center">
  <a href="docs/vedic_alu_schematic.png"><img src="docs/vedic_alu_schematic.png" alt="Detailed Vivado RTL schematic of the Vedic ALU timing wrapper" width="100%"></a>
</p>
<p align="center"><em>Figure 1. Detailed RTL schematic of the 16-bit Vedic ALU with registered timing wrapper.</em></p>

The schematic contains the complete interconnected RTL logic and register stages. Click the image for its full-resolution version, or open the [original vector PDF](docs/vedic_alu_schematic.pdf) to inspect individual gates and signals at higher magnification. The simplified architecture diagram above provides a more readable overview.

## 4. Arithmetic design

| Operation | Implementation |
|---|---|
| Addition | Sankalana-inspired ripple-carry addition using explicit full-adder cells |
| Subtraction | Nikhilam-inspired complement-based subtraction using A + ~B + 1 |
| Multiplication | Urdhva-Tiryagbhyam-inspired vertical and crosswise partial products |
| Division | Paravartya-inspired binary restoring division with explicit comparison and subtraction |

These names describe the mathematical inspiration; the RTL uses binary digital logic rather than decimal Vedic arithmetic directly.

### Hierarchical multiplication

The 4 × 4 multiplier forms the base block. Four such blocks form an 8 × 8 multiplier, and four 8 × 8 blocks form the 16 × 16 multiplier. For 16-bit operands split into high and low bytes, the product is assembled as:

`P = A_low × B_low + ((A_high × B_low + A_low × B_high) << 8) + ((A_high × B_high) << 16)`

The full 32-bit product is retained in 16-bit mode. Smaller modes mask the operands before computation.

## 5. Width selection

| `width_mode` | Active operand width | Multiplication result width |
|---|---:|---:|
| `00` | 4 bits | 8 bits |
| `01` | 8 bits | 16 bits |
| `10` | 16 bits | 32 bits |
| `11` | 16 bits | 32 bits |

Unused upper operand bits are ignored in the smaller modes.

## 6. Instruction set

| Opcode | Operation | Description |
|---|---|---|
| `0000` | ADD | Addition, including carry bit |
| `0001` | SUB | Width-limited subtraction |
| `0010` | MUL | Full-width product |
| `0011` | DIV | Packed remainder and quotient |
| `0100` | AND | Bitwise AND |
| `0101` | OR | Bitwise OR |
| `0110` | XOR | Bitwise XOR |
| `0111` | XNOR | Bitwise XNOR |
| `1000` | NOT | Complement of operand A |
| `1001` | NAND | Bitwise NAND |
| `1010` | NOR | Bitwise NOR |
| `1101` | SHL | Single-bit left shift, retaining the shifted-out bit |
| `1110` | SHR | Single-bit logical right shift |
| `1111` | PASS | Pass operand A |

Opcodes `1011` and `1100` are unassigned and produce a zero result with overflow cleared.

## 7. Core interface

| Port | Width | Description |
|---|---:|---|
| `clk` | 1 | Interface compatibility; core datapath is combinational |
| `reset` | 1 | Active-high reset gating outputs |
| `start` | 1 | Valid qualification |
| `width_mode` | 2 | Active operand width |
| `opcode` | 4 | Operation selection |
| `operand_a`, `operand_b` | 16 each | Unsigned input operands |
| `result` | 32 | Arithmetic or logical output |
| `valid` | 1 | Asserted when start is high and reset is low |
| `overflow` | 1 | Operation-dependent carry, borrow, width overflow or divide-by-zero indication |
| `zero_flag` | 1 | Asserted for a zero result outside reset |

Division packs the remainder above the quotient using the selected operand width. Division by zero produces all ones in the corresponding packed result field and asserts overflow. The overflow flag is not a signed two's-complement overflow indicator.

## 8. Example operations

Illustrative expected outputs from the RTL interface (not simulation logs):

| Mode | Operation | A | B | Expected result (hex) | Overflow |
|---|---|---:|---:|---|---:|
| 4-bit | ADD | 15 | 1 | `00000010` | 1 |
| 8-bit | SUB | 20 | 7 | `0000000D` | 0 |
| 16-bit | MUL | 12 | 13 | `0000009C` | 0 |
| 16-bit | DIV | 17 | 5 | `00020003` | 0 |
| 8-bit | DIV | 17 | 5 | `00000203` | 0 |
| 4-bit | DIV | 7 | 0 | `000000FF` | 1 |

## 9. Research results

The project comparison reported a **26.9% reduction in estimated critical-path delay** for the Vedic design relative to the conventional ALU, with an increase of **55 LUTs**. This illustrates a speed-versus-area trade-off rather than a universal improvement in every metric.

These are previously reported project figures, not a fresh synthesis run. Consult the linked publication and original Vivado reports for the complete experimental setup and absolute values. A 10 MHz constraint is the target clock used in the supplied XDC, not a measured maximum operating frequency.

## 10. Repository layout

```text
vedic-alu-fpga/
├── rtl/
│   ├── Vedic_ALU_16bit.v
│   └── Vedic_ALU_16bit_timing_wrapper.v
├── constraints/
│   └── constraints.xdc
├── docs/
│   ├── vedic_alu_schematic.png
│   └── vedic_alu_schematic.pdf
└── README.md
```

Additional conventional RTL, testbenches and original timing/utilization reports can be maintained in `conventional/`, `testbench/` and `results/` as they become available.

## 11. Reproduce in Vivado

Requirements: AMD/Xilinx Vivado and an appropriate FPGA target. Use the same device, speed grade, tool version and synthesis/implementation settings as the original experiment for a meaningful comparison.

1. Clone the repository:
   ```bash
   git clone https://github.com/ShubhanTelang/vedic-alu-fpga.git
   cd vedic-alu-fpga
   ```
2. Create a new RTL project in Vivado and select the target FPGA part.
3. Add both Verilog files in `rtl/` as design sources.
4. Set `Vedic_ALU_16bit_timing_wrapper` as the top module for timing evaluation.
5. Add `constraints/constraints.xdc` as a constraint source.
6. Run synthesis and implementation, then inspect timing and utilization reports.
7. For functional simulation, add a testbench as a simulation source and exercise every opcode, width mode, reset and boundary condition.

The supplied clock constraint is:

```tcl
create_clock -period 100.000 -name clk [get_ports clk]
```

For comparison with a conventional ALU, use equivalent functionality, interfaces, timing wrappers and tool settings. The supplied constraint is for timing analysis; board-specific pin assignments are not included.

## 12. Publication and attribution

This repository accompanies the research work available through [IEEE Xplore, document 11683082](https://ieeexplore.ieee.org/document/11683082). Please refer to the publication for the complete author list and cite the original work when discussing its research findings.

Repository maintained by [Shubhan Telang](https://github.com/ShubhanTelang). The project is a collaborative research effort; repository maintenance does not imply sole authorship.

## 13. Future work

- Add automated self-checking regression tests for all supported operations.
- Publish the conventional baseline and original timing and utilization reports.
- Investigate pipelining, resource sharing and alternative divider architectures.
- Evaluate timing, area and power across FPGA targets under consistent constraints.
