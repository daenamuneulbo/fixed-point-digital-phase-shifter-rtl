# fixed-point-digital-phase-shifter-rtl
LUT-based Fixed-Point Digital Phase Shifter implemented in Verilog RTL for wireless beamforming applications.

**Author:** Jae-won Lee  

---

## 1. Overview
This repository implements an **8-bit Signed (Q1.7) LUT-based Digital Phase Shifter** in **Verilog RTL** for wireless communication and MIMO beamforming applications. In **Phase 2**, the design is upgraded from 8-step ($45^\circ$) to **16-step ($22.5^\circ$)** phase resolution and incorporates **round-to-nearest compensation (`+0.5 LSB`)** to eliminate 2's complement truncation bias.

## 2. Background & Motivation
- Inspired by undergraduate research (**KU-ACE**) on MIMO beamforming systems.
- Designed to translate theoretical RF/baseband phase-shifting concepts into synthesizable digital hardware using 2's complement fixed-point arithmetic and a Look-Up Table (LUT) architecture.

## 3. Architecture & Evolution (Phase 1 $\rightarrow$ Phase 2)

| Feature | Phase 1 (Baseline) | Phase 2 (Current) | Engineering Impact |
| :--- | :--- | :--- | :--- |
| **Phase Index (`phase_idx`)** | 3-bit (8 steps, $45^\circ$ resolution) | **4-bit (16 steps, $22.5^\circ$ resolution)** | Doubles beam-steering angular resolution |
| **Scaling Method** | Direct bit-slicing (`prod[14:7]`, Floor) | **Rounding (`(prod + 16'sd64)[14:7]`)** | Eliminates `-1 LSB` negative floor bias; ensures $\pm$ symmetry |
| **Data Format** | 8-bit Signed Q1.7 (`±127` clamped) | 8-bit Signed Q1.7 (`±127` clamped) | Prevents overflow during addition & multiplication |
| **Pipeline Latency** | 1 clock cycle | 1 clock cycle | Maintains deterministic single-cycle throughput |

### Hardware Pipeline Flow (Phase 2)
1. **Inputs:** `clk`, `rst_n` (active-low async reset), `in_valid`, `phase_idx[3:0]`, `data_in[7:0]` (signed Q1.7)
2. **Combinational LUT (`always @(*)`):** Maps 4-bit `phase_idx` (`0` to `15`) to 8-bit signed Q1.7 `cos_lut` and `sin_lut` coefficients.
3. **Fixed-Point Multiplication:** Computes $8 \times 8$-bit signed products (`prod_i`, `prod_q`, 16-bit).
4. **Rounding & Scaling:** Adds `16'sd64` ($0.5\text{ LSB} = 2^6$) prior to arithmetic right shift (`>>> 7` via `[14:7]` bit-slicing).
5. **Output Registers (`always @(posedge clk)`):** Synchronizes `out_valid`, `out_i[7:0]`, and `out_q[7:0]` with 1-clock latency.

## 4. Verification Summary (Icarus Verilog)
Verified all 16 phase indices ($0^\circ$ to $337.5^\circ$) with a constant input (`data_in = 100`) at 100 MHz (`10 ns` clock period):

| `phase_idx` | Angle | `cos_lut` | `sin_lut` | Ideal ($I, Q$) | Phase 2 RTL (`out_i`, `out_q`) |
| :---: | :---: | :---: | :---: | :---: | :---: |
| `4'd0` | $0.0^\circ$ | `127` | `0` | `(99.2, 0.0)` | `(99, 0)` |
| `4'd1` | $22.5^\circ$ | `117` | `49` | `(91.4, 38.3)` | `(91, 38)` |
| `4'd2` | $45.0^\circ$ | `90` | `90` | `(70.3, 70.3)` | `(70, 70)` |
| `4'd3` | $67.5^\circ$ | `49` | `117` | `(38.3, 91.4)` | `(38, 91)` |
| `4'd4` | $90.0^\circ$ | `0` | `127` | `(0.0, 99.2)` | `(0, 99)` |
| `4'd5` | $112.5^\circ$ | `-49` | `117` | `(-38.3, 91.4)` | `(-38, 91)` |
| `4'd6` | $135.0^\circ$ | `-90` | `90` | `(-70.3, 70.3)` | `(-70, 70)` |
| `4'd7` | $157.5^\circ$ | `-117` | `49` | `(-91.4, 38.3)` | `(-91, 38)` |
| `4'd8` | $180.0^\circ$ | `-127` | `0` | `(-99.2, 0.0)` | `(-99, 0)` |
| `4'd9` | $202.5^\circ$ | `-117` | `-49` | `(-91.4, -38.3)` | `(-91, -38)` |
| `4'd10` | $225.0^\circ$ | `-90` | `-90` | `(-70.3, -70.3)` | `(-70, -70)` |
| `4'd11` | $247.5^\circ$ | `-49` | `-117` | `(-38.3, -91.4)` | `(-38, -91)` |
| `4'd12` | $270.0^\circ$ | `0` | `-127` | `(0.0, -99.2)` | `(0, -99)` |
| `4'd13` | $292.5^\circ$ | `49` | `-117` | `(38.3, -91.4)` | `(38, -91)` |
| `4'd14` | $315.0^\circ$ | `90` | `-90` | `(70.3, -70.3)` | `(70, -70)` |
| `4'd15` | $337.5^\circ$ | `117` | `-49` | `(91.4, -38.3)` | `(91, -38)` |

> **Key Improvement Verified:** Unlike Phase 1 (where $135^\circ$ and $180^\circ$ produced `-71` and `-100` due to 2's complement floor truncation), adding `16'sd64` before bit-slicing yields exact symmetric magnitudes (`±70`, `±99`, `±91`, `±38`) across all four quadrants.

## 5. Directory Structure
```text
fixed-point-digital-phase-shifter-rtl/
├── rtl/
│   └── phase_shifter.v       # 16-step Q1.7 phase shifter with rounding
├── tb/
│   └── tb_phase_shifter.v    # 16-phase sweep verification testbench
└── README.md
