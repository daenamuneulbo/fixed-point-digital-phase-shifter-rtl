# fixed-point-digital-phase-shifter-rtl
LUT-based Fixed-Point Digital Phase Shifter implemented in Verilog RTL for wireless beamforming applications.

**Author:** Jae-won Lee  

## 1. Overview
This repository implements a **LUT-based Fixed-Point Digital Phase Shifter** in **Verilog RTL** for wireless communication and beamforming applications.

## 2. Background & Motivation
- Inspired by undergraduate research (KU-ACE) on MIMO beamforming systems.
- Designed to translate theoretical phase-shifting concepts into synthesizable digital hardware using fixed-point arithmetic and a Look-Up Table (LUT) architecture.

## 3. Target Architecture (Phase 1)
- **Inputs:** Digital input signal (`data_in`), phase selection index (`phase_idx`), `clk`, `rst_n`
- **Core Logic:** LUT coefficient lookup $\rightarrow$ Fixed-point multiplication $\rightarrow$ Bit-shift scaling
- **Output:** Phase-weighted digital output signal (`data_out`)

## 4. Directory Structure
- `rtl/` : Synthesizable Verilog RTL source files
- `tb/` : Testbenches for functional simulation and verification
- `docs/` : Block diagrams, timing diagrams, and design notes
