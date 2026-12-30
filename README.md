# fixed-point-digital-phase-shifter-rtl
LUT-based Fixed-Point Digital Phase Shifter implemented in Verilog RTL for wireless beamforming applications.

**Author:** Jae-won Lee  

---

## 1. Overview
This repository implements an **8-bit Signed (Q1.7) LUT-based Complex Digital Phase Shifter** in **Verilog RTL** for wireless communication and MIMO beamforming applications. In **Phase 3**, the architecture is upgraded from a real-only input model to a **full complex baseband (I/Q) phase rotator** featuring a **2-stage pipeline** and **8-bit overflow saturation logic**.

$$(I_{in} + jQ_{in})(\cos\theta + j\sin\theta) = (I_{in}\cos\theta - Q_{in}\sin\theta) + j(I_{in}\sin\theta + Q_{in}\cos\theta)$$

## 2. Background & Motivation
- Inspired by undergraduate research (**KU-ACE**) on mmWave and Massive MIMO beamforming systems.
- Designed to translate theoretical RF/baseband phase-shifting concepts into synthesizable digital hardware using 2's complement fixed-point arithmetic, pipelining, and overflow protection.

## 3. Architecture Evolution (Phase 1 $\rightarrow$ Phase 3)

| Feature | Phase 1 (Baseline) | Phase 2 (Precision) | Phase 3 (Current) |
| :--- | :--- | :--- | :--- |
| **Input Signal** | Real only (`data_in[7:0]`) | Real only (`data_in[7:0]`) | **Complex I/Q (`in_i[7:0]`, `in_q[7:0]`)** |
| **Phase Resolution** | 3-bit (8 steps, $45^\circ$) | 4-bit (16 steps, $22.5^\circ$) | **4-bit (16 steps, $22.5^\circ$)** |
| **Arithmetic Core** | 2 multipliers | 2 multipliers | **4 multipliers + 2 add/sub (17-bit internal)** |
| **Scaling & Rounding** | Floor (`[14:7]`) | `+0.5 LSB` (`+16'sd64`) | **`+0.5 LSB` (`+17'sd64`) + `>>> 7`** |
| **Overflow Handling** | Coefficient clamping (`±127`) | Coefficient clamping (`±127`) | **8-bit Saturation (`[-128, +127]` clamping)** |
| **Pipeline Depth** | 1-stage (1-cycle latency) | 1-stage (1-cycle latency) | **2-stage (2-cycle latency, 1 sample/clk)** |

### Hardware Pipeline Architecture (Phase 3)
1. **Stage 0 — Combinational LUT (`always @(*)`):** Maps 4-bit `phase_idx` (`0`–`15`) to 8-bit signed Q1.7 `cos_lut` and `sin_lut` coefficients (`±127` symmetric clamping).
2. **Stage 1 — Complex Multiplication (Pipeline Regs):** Computes four $8 \times 8$-bit signed products (`p_icos`, `p_qsin`, `p_isin`, `p_qcos`) and registers `in_valid` into `vld_s1` to isolate the multiplier critical path.
3. **Stage 2 — Add/Sub, Rounding, Scaling & Saturation:**
   - Computes 17-bit signed sums (`p_icos - p_qsin + 17'sd64`, `p_isin + p_qcos + 17'sd64`) to prevent intermediate overflow and apply round-to-nearest (`+0.5 LSB`).
   - Scales by $2^{-7}$ via bit-slicing (`[16:7]`, 10-bit signed).
   - Clamps out-of-range values to `[-128, +127]` (preventing 2's complement wrap-around) and registers `out_valid`, `out_i`, and `out_q`.

## 4. Verification Summary (Icarus Verilog)
Simulated at 100 MHz (`10 ns` clock period) verifying 2-cycle pipeline alignment, full 16-angle rotation, complex I/Q rotation, and overflow saturation:

### Key Complex & Saturation Test Cases
| Test Case | `phase_idx` (Angle) | Input `(in_i, in_q)` | Ideal Output | RTL Output `(out_i, out_q)` | Verification Point |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **Real Sweep (Sample)** | `4'd0` ($0.0^\circ$) | `(100, 0)` | `(99.2, 0.0)` | `(99, 0)` | Symmetric Q1.7 scaling |
| **Real Sweep (Sample)** | `4'd6` ($135.0^\circ$) | `(100, 0)` | `(-70.3, 70.3)` | `(-70, 70)` | `+0.5 LSB` rounding symmetry |
| **Complex Rotation** | `4'd2` ($45.0^\circ$) | `(70, 70)` | `(0.0, 98.4)` | `(0, 98)` | Complex I/Q cross-term cancellation |
| **Positive Saturation** | `4'd2` ($45.0^\circ$) | `(100, 100)` | `(0.0, +140.6)` | **`(0, 127)`** | Upper clamping (`+127`, no wrap-around) |
| **Negative Saturation** | `4'd2` ($45.0^\circ$) | `(-100, -100)` | `(0.0, -140.6)` | **`(0, -128)`** | Lower clamping (`-128`, no wrap-around) |

> **Design Note:** Without saturation logic, rotating `(100, 100)` by $45^\circ$ (`+141`) would wrap around in 8-bit 2's complement to `-115`, severely distorting constellation symbols. Explicit 10-bit to 8-bit saturation preserves signal polarity and limits clipping distortion.

## 5. Directory Structure
```text
fixed-point-digital-phase-shifter-rtl/
├── rtl/
│   └── phase_shifter.v       # 2-stage pipelined complex I/Q phase shifter with saturation
├── tb/
│   └── tb_phase_shifter.v    # 16-angle, complex rotation & saturation testbench
└── README.md
