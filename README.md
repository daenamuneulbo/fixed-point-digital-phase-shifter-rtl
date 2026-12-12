# fixed-point-digital-phase-shifter-rtl
LUT-based Fixed-Point Digital Phase Shifter implemented in Verilog RTL for wireless beamforming applications.

**Author:** Jae-won Lee  

## 1. Overview
This repository implements an **8-bit Signed (Q1.7) LUT-based Digital Phase Shifter** in **Verilog RTL** for wireless communication and MIMO beamforming applications. It rotates a real baseband input signal by 8 discrete phase angles ($0^\circ$ to $315^\circ$ in $45^\circ$ steps) to generate complex I/Q outputs (`out_i`, `out_q`) with 1-clock pipeline latency.

## 2. Background & Motivation
- Inspired by undergraduate research (**KU-ACE**) on MIMO beamforming systems.
- Designed to translate theoretical RF/baseband phase-shifting concepts into synthesizable digital hardware using 2's complement fixed-point arithmetic and a Look-Up Table (LUT) architecture.

## 3. Target Architecture (Phase 1)
- **Data Format:** 8-bit Signed Fixed-Point (**Q1.7**, range `-128` to `+127`, symmetric coefficient clamping at `±127` to prevent overflow)
- **Phase Resolution:** 8 steps ($0^\circ, 45^\circ, 90^\circ, 135^\circ, 180^\circ, 225^\circ, 270^\circ, 315^\circ$) selected via 3-bit `phase_idx`
- **Inputs:** `clk`, `rst_n` (active-low), `in_valid`, `phase_idx[2:0]`, `data_in[7:0]` (signed)
- **Core Pipeline:** Combinational LUT lookup (`cos`/`sin`) $\rightarrow$ $8 \times 8$-bit signed multiplication $\rightarrow$ Arithmetic right-shift scaling (`>>> 7` via bit-slicing `[14:7]`) $\rightarrow$ Registered output stage
- **Outputs:** `out_valid`, `out_i[7:0]` (signed), `out_q[7:0]` (signed)

## 4. Verification Summary (Icarus Verilog)
Verified all 8 phase indices with a constant input (`data_in = 100`):

| `phase_idx` | Angle | `cos` (Q1.7) | `sin` (Q1.7) | Expected ($I, Q$) | RTL Output (`out_i`, `out_q`) |
| :---: | :---: | :---: | :---: | :---: | :---: |
| `3'b000` | $0^\circ$ | `127` | `0` | `(99.2, 0.0)` | `(99, 0)` |
| `3'b001` | $45^\circ$ | `90` | `90` | `(70.3, 70.3)` | `(70, 70)` |
| `3'b010` | $90^\circ$ | `0` | `127` | `(0.0, 99.2)` | `(0, 99)` |
| `3'b011` | $135^\circ$ | `-90` | `90` | `(-70.3, 70.3)` | `(-71, 70)` |
| `3'b100` | $180^\circ$ | `-127` | `0` | `(-99.2, 0.0)` | `(-100, 0)` |
| `3'b101` | $225^\circ$ | `-90` | `-90` | `(-70.3, -70.3)` | `(-71, -71)` |
| `3'b110` | $270^\circ$ | `0` | `-127` | `(0.0, -99.2)` | `(0, -100)` |
| `3'b111` | $315^\circ$ | `90` | `-90` | `(70.3, -70.3)` | `(70, -71)` |

> **Design Note:** Negative outputs exhibit a `-1 LSB` floor offset due to 2's complement truncation during bit-slicing (`[14:7]`). Rounding compensation (`+64` before shift) and complex I/Q input support are planned for Phase 2.

## 5. Directory Structure
- `rtl/` : Synthesizable Verilog RTL source files (`phase_shifter.v`)
- `tb/` : Testbenches for functional simulation (`tb_phase_shifter.v`)
