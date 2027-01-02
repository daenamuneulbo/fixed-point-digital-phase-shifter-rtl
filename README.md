# fixed-point-digital-phase-shifter-rtl
**4-Channel Parallel Digital Receive Beamformer & Q1.7 Fixed-Point Phase Shifter in Verilog RTL**

**Author:** Jae-won Lee  
**Language / Tools:** Verilog-2001 (Synthesizable RTL), Icarus Verilog, EDA Playground / EPWave

---

## 1. Overview
This repository implements a synthesizable **8-bit Fixed-Point (Q1.7) Complex Digital Phase Shifter** and scales it into a **4-Channel Parallel Digital Receive Beamformer** (`beamformer_4ch_top`) in Verilog RTL.

The project was developed iteratively across **5 Phases**, progressing from a basic real-input LUT phase shifter to a pipelined, area-optimized complex rotator (75% LUT reduction via quarter-wave symmetry), and finally to an overflow-free 4-antenna parallel beamforming architecture with a pipelined adder tree.

---

## 2. Background & Motivation
- Inspired by undergraduate research (**KU-ACE**) on Massive MIMO and millimeter-wave beamforming theory.
- Designed to bridge communication theory and digital hardware implementation by addressing real-world RTL constraints: **fixed-point quantization error, 2's complement overflow/wrap-around, LUT area optimization, pipeline latency synchronization, and parallel area–speed trade-offs**.

---

## 3. Design Evolution (Phase 1 → Phase 5)

| Phase | Milestone | Key Architectural & Engineering Improvements |
| :---: | :--- | :--- |
| **Phase 1** | 8-Step Real Phase Shifter | 8-bit Signed Q1.7 format (`±127` symmetric clamping), 3-bit `phase_idx` ($45^\circ$ step), 1-cycle latency. Identified `-1 LSB` floor bias on negative outputs due to 2's complement bit-slicing. |
| **Phase 2** | 16-Step & Rounding Compensation | Expanded to 4-bit `phase_idx` (16 steps, $22.5^\circ$ resolution). Added `+0.5 LSB` (`+64`) rounding offset before `>>> 7` shift, eliminating negative `-1 LSB` asymmetry. |
| **Phase 3** | Complex I/Q & 2-Stage Pipeline | Upgraded to full complex rotation $(I_{in}+jQ_{in})(\cos\theta+j\sin\theta)$ with 2-stage pipelining (`vld_s1` sync), 17-bit internal add/sub width, 10-bit pre-clipping check, and `[-128, +127]` saturation logic. |
| **Phase 4** | Quarter-Wave Symmetry Optimization | Reduced LUT storage by **75%** (16 entries → 4 base entries for $0^\circ \sim 67.5^\circ$) using quadrant decoding (`phase_idx[3:2]`) and sign/swap logic. Built `out_valid`-driven self-checking testbench. |
| **Phase 5** | 4-Channel Parallel Beamformer | Instantiated 4 parallel `phase_shifter` cores (`u_ps0`~`u_ps3`) feeding a 2-stage pipelined **Adder Tree** (9-bit → 10-bit output) for overflow-free coherent combining (`4-cycle latency`, `1 sample/clk throughput`). |

---

## 4. System Architecture (Phase 5 Top-Level)

### 4.1 Block Diagram
```text
ch0 (I, Q, idx) ──▶ [ phase_shifter #0 ] ──┐
                    (Stage 1~2: 2 clk)     ├──▶ [ Stage 3: 9-bit Reg ] ──┐
ch1 (I, Q, idx) ──▶ [ phase_shifter #1 ] ──┘    (sum01_i, sum01_q)       │
                                                                         ├──▶ [ Stage 4: 10-bit Reg ] ──▶ beam_out (I, Q)
ch2 (I, Q, idx) ──▶ [ phase_shifter #2 ] ──┐    (sum23_i, sum23_q)       │    out_valid (4-clk sync)
                    (Stage 1~2: 2 clk)     ├──▶ [ Stage 3: 9-bit Reg ] ──┘
ch3 (I, Q, idx) ──▶ [ phase_shifter #3 ] ──┘
```

### 4.2 Mathematical Formulation
Each channel rotates its complex baseband input by $\theta_k = p_k \times 22.5^\circ$ (where $p_k$ is `phase_idx_k`), and the adder tree coherently sums all 4 channels:

$$y[n] = \sum_{k=0}^{3} (I_k + jQ_k)(\cos\theta_k + j\sin\theta_k)$$

### 4.3 Hardware Specifications

| Parameter | Specification |
| :--- | :--- |
| **Input Format** | 4-Channel Complex Baseband, 8-bit Signed Q1.7 (`in_i_0..3`, `in_q_0..3`) |
| **Phase Control** | 4-bit per channel (`phase_idx_0..3`), 16 steps ($0^\circ \sim 337.5^\circ$, $22.5^\circ$/step) |
| **LUT Optimization** | 4-entry Quarter-Wave LUT per channel (**75% LUT reduction** vs. 16-entry) |
| **Arithmetic Protection** | `+64` (+0.5 LSB) rounding, 17-bit internal sum, 8-bit per-channel saturation (`[-128, +127]`) |
| **Adder Tree Bit-Growth** | Stage 3: 9-bit signed (`[-256, +255]`) → Stage 4: 10-bit signed (`[-512, +511]`) |
| **Pipeline / Throughput** | **4-cycle latency** (`in_valid` → `vld_s1` → `ps_valid` → `vld_s3` → `out_valid`), **1 sample/clk** |
| **Reset Scheme** | Asynchronous Active-Low Reset (`rst_n`) |

---

## 5. Key Design Decisions
1. **Eliminating Truncation Bias (`+0.5 LSB` Rounding):** Standard 2's complement right-shift (`>>> 7`) rounds toward $-\infty$, causing a `-1 LSB` error on negative numbers (e.g., `-70.3` → `-71`). Adding `17'sd64` before shifting achieves symmetric nearest-integer rounding across positive and negative values with minimal adder cost.
2. **Preventing Wrap-Around via Bit-Width Growth & Saturation:** Rotating corner inputs such as `(100, 100)` by $45^\circ$ yields a magnitude of `~141`, exceeding the 8-bit signed limit (`+127`). Extending intermediate wires to 17 bits (`sum_i/q`) and 10 bits (`shift_i/q`) before clamping prevents destructive sign wrap-around.
3. **75% LUT Reduction via Quarter-Wave Symmetry:** Storing only the first quadrant (`0°`, `22.5°`, `45°`, `67.5°`) and deriving the remaining three quadrants via sign inversion and `cos`/`sin` swapping significantly reduces combinational area when replicated across 4 parallel channels.
4. **Overflow-Free 10-Bit Beam Output:** Summing four 8-bit signed channels (`[-128, +127]`) spans `[-512, +508]`. Expanding the adder tree from 8-bit → 9-bit → 10-bit guarantees zero overflow even under simultaneous 4-channel saturation.

---

## 6. Verification Results (Self-Checking Testbenches)

### 6.1 Single-Channel Unit Test (`tb/tb_phase_shifter.v`)
- Verified all 16 phase angles ($0^\circ \sim 337.5^\circ$), complex I/Q rotation, and positive/negative saturation corner cases via an `out_valid`-synchronized self-checking task (`check_one`).
- **Result:** `TOTAL=19 | PASS=19 | FAIL=0`

### 6.2 4-Channel Beamformer Integration Test (`tb/tb_beamformer_4ch.v`)
Verified physical beamforming scenarios and hardware corner cases automatically across the 4-cycle pipeline:

| Test Case | Scenario | Channel Inputs / Phase Shifts | Expected `(I, Q)` | RTL Output `(I, Q)` | Status |
| :---: | :--- | :--- | :---: | :---: | :---: |
| **Test 1** | **Broadside Constructive Combining** | 4× `(100, 0)` @ `0°` (4× coherent gain) | `(396, 0)` | `(396, 0)` | **PASS** |
| **Test 2** | **ULA Phase Alignment** | Incoming `0°, 45°, 90°, 135°` compensated by `0°, -45°, -90°, -135°` | `(394, 0)` | `(394, 0)` | **PASS** |
| **Test 3** | **Destructive Interference (Nulling)** | 4× `(100, 0)` @ `0°, 180°, 90°, 270°` (complete cancellation) | `(0, 0)` | `(0, 0)` | **PASS** |
| **Test 4** | **+45° Complex Beam Steering** | 4× `(100, 0)` steered by `+45°` (`idx=2`) | `(280, 280)` | `(280, 280)` | **PASS** |
| **Test 5** | **4-Ch Positive Saturation Boundary** | 4× `(100, 100)` @ `+45°` (`+127 × 4`) | `(0, 508)` | `(0, 508)` | **PASS** |
| **Test 6** | **4-Ch Negative Saturation Boundary** | 4× `(-100, -100)` @ `+45°` (`-128 × 4`) | `(0, -512)` | `(0, -512)` | **PASS** |

- **Result:** `TOTAL=6 | PASS=6 | FAIL=0`

---

## 7. Directory Structure & How to Simulate

```text
fixed-point-digital-phase-shifter-rtl/
├── rtl/
│   ├── phase_shifter.v        # Phase 4: Q1.7 complex phase shifter (Quarter-Wave LUT, 2-stage pipeline)
│   └── beamformer_4ch_top.v   # Phase 5: 4-channel parallel beamformer with 2-stage adder tree
├── tb/
│   ├── tb_phase_shifter.v     # Unit testbench (19 self-checking cases)
│   └── tb_beamformer_4ch.v    # Top-level integration testbench (6 beamforming & boundary cases)
└── README.md
```

### Run Simulation (Icarus Verilog)
```bash
# 1. Single-Channel Phase Shifter Unit Test
iverilog -Wall -g2012 -o sim_ps.out rtl/phase_shifter.v tb/tb_phase_shifter.v
vvp sim_ps.out

# 2. 4-Channel Beamformer Top-Level Integration Test
iverilog -Wall -g2012 -o sim_bf.out rtl/phase_shifter.v rtl/beamformer_4ch_top.v tb/tb_beamformer_4ch.v
vvp sim_bf.out
```

---

## 8. Future Work
- **FPGA Synthesis & Timing Analysis (Vivado):** Compare post-synthesis LUT utilization and $f_{max}$ between Phase 3 (16-entry LUT) and Phase 4/5 (4-entry Quarter-Wave LUT + 4-ch Adder Tree).
- **Optional Output Scaling:** Add configurable `÷4` (`>>> 2`) scaling with rounding at Stage 4 for fixed 8-bit downstream modem interfaces.
