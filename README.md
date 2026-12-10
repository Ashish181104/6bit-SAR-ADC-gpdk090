# 6-bit 1 MS/s SAR ADC in 90 nm CMOS (`gpdk090`)

A complete transistor-level **6-bit Successive Approximation Register (SAR) Analog-to-Digital Converter** operating at **1 MS/s** (8 MHz internal SAR clock), designed and verified in **Cadence Virtuoso (`gpdk090`) / Spectre** and cross-verified in **ngspice-42** using PTM 90 nm BSIM4 models.

> **Spice It Up 2026 — Project B**  
> **Team Bare-Metal Trio:** Ashish Kumar Kashyap (Team Leader, `20244043`) · Akash Kumar (`20244013`) · Pratyush Ojha (`20244132`)  
> **Mentor:** Kritika Parihar (Final Year, B.Tech)

---

## Key Specifications & Measured Results

| Parameter | Target Spec | Achieved (Spectre / ngspice) | Notes |
| :--- | :---: | :---: | :--- |
| **Resolution** | 6 bit (64 codes) | **6 bit** | `1 LSB = 1 V / 64 = 15.625 mV` |
| **Sample Rate / Clock** | 1 MS/s (8 MHz clk) | **1 MS/s** | 8 cycles × 125 ns = 1 µs conversion |
| **Supply & Reference (`VDD = VREF`)** | 1.0 V | **1.0 V** | Full-scale input range `0 – 1 V` |
| **Common-Mode (`VCM`)** | 0.5 V | **0.5 V** | Top-plate reset & comparator reference |
| **Unit Capacitance (`Cu`) / Total (`Ctot`)** | 20 fF / 1.28 pF | **20 fF / 1.28 pF** | Binary-weighted `32C–1C` + `1C` dummy |
| **Static Error (64 DC steps)** | ≤ ±1 LSB, no missing codes | **0 LSB error, 0 missing codes** | Tested at `Vin = (k + 0.5)·LSB` |
| **SNDR (SINAD)** | ≥ 34 dB (≥ 31 dB corners) | **37.42 dB** (NN / SS / FF) | 0.28 dB below ideal 6-bit limit (37.70 dB) |
| **ENOB** | ≥ 5.5 bit (≥ 5.0 bit corners) | **5.92 bit** (NN / SS / FF) | 64-point coherent FFT (`109.375 kHz`) |
| **SFDR** | — | **46.35 dBc** (NN / SS / FF) | No measurable harmonic distortion |
| **Total Power (`VDD = 1 V`)** | ≤ 100 µW (≤ 150 µW corners) | **1.32 µW** (NN) / **1.28 µW** (SS) / **1.38 µW** (FF) | C-DAC + Comparator/Latch + SAR Logic |

---

## Architecture Overview

![SAR ADC Binary Search Architecture](docs/images/architecture/binary_search_block_diagram.png)

1. **Sample (`PHIS = 1`, `PHIS0 = 1`):** Input transmission gate (`tg_in`) charges the bottom plates of the 1.28 pF C-DAC (`CDAC`) to `VIN` while `s0_switch` holds the common top plate (`TOP`) at `VCM = 0.5 V`. `PHIS0` opens 2 ns before `PHIS` for **bottom-plate sampling**, eliminating signal-dependent charge injection.
2. **Guess (`T5 → T0`):** Starting from MSB (`B5`), `sar_logic` forces each trial bit to `1`, shifting `TOP` via `Vx = Vcm - Vin + Vdac`.
3. **Compare (`CLK`):** The clocked StrongARM comparator + SR latch (`com`) evaluates `Vx < Vcm` (`Q = 1` keeps the bit; `Q = 0` clears it).
4. **Repeat:** After 6 bit trials (completed by ~879 ns), the 6-bit code `B5...B0` is read out at `0.95 µs` before the next `1 µs` frame.

<p align="center">
  <img src="docs/images/schematics/00_final_sar_top.png" alt="Final_SAR Top-Level Schematic" width="48%"/>
  <img src="docs/images/architecture/timing_diagram_1us.png" alt="1 us Conversion Timing Diagram" width="48%"/>
</p>

---

## Building Blocks (Bottom-Up Hierarchy)

| Block | Cell Name | Key Sizing (`L = 100 nm`) & Function | Schematic |
| :--- | :--- | :--- | :---: |
| **Logic Gates** | `inv`, `nand`, `nor` | `inv` (P 1u / N 500n), `nand` (all 1u), `nor` (P 2u / N 500n) | [inv](docs/images/schematics/01_inv.png) · [nand2](docs/images/schematics/02_nand2.png) · [nor2](docs/images/schematics/03_nor2.png) |
| **Small Switch** | `switch` | CMOS transmission gate (N 500n, P 1u) | [switch](docs/images/schematics/04_switch_tg.png) |
| **Input Switch** | `tg_in` | Wide CMOS TG (N 4u, P 8u), `Ron,max = 0.98 kΩ` | [tg_in](docs/images/schematics/05_tg_in.png) |
| **Top-Plate Switch** | `s0_switch` | Single NMOS (2u / 100n) resetting `TOP` to `VCM = 0.5 V` | [s0_switch](docs/images/schematics/06_s0_switch.png) |
| **Bottom-Plate Switch** | `bps` | NAND/NOR driver + TG (`BUS`) + PMOS (`VREF`) + NMOS (`GND`) | [bps](docs/images/schematics/07_bps.png) |
| **Capacitor DAC** | `CDAC` | `640f, 320f, 160f, 80f, 40f, 20f` + `20f` dummy (`1.28 pF`) | [CDAC](docs/images/schematics/08_cdac.png) |
| **StrongARM Latch** | `strongarm` | Dynamic clocked comparator, `86 ps` delay at `ΔV = 4 mV` | [strongarm](docs/images/schematics/09_strongarm_comparator.png) |
| **SR Latch** | `sr_latch` | Cross-coupled NOR2 latch holding decision during reset | [sr_latch](docs/images/schematics/10_sr_latch.png) |
| **Complete Comparator** | `com` | `strongarm` + 2 equal-load inverter buffers + `sr_latch` | [com](docs/images/schematics/11_complete_comparator_com.png) |
| **SAR Bit Cell** | `sar_bit` | Trial/latch/reset cell using 2 switches, 2 inverters, 2 NANDs | [sar_bit](docs/images/schematics/12_sar_bit.png) |
| **SAR Logic** | `sar_logic` | 6 × `sar_bit` cells controlled by `T5...T0`, `CMP`, `RSTB` | [sar_logic](docs/images/schematics/13_sar_logic.png) |

---

## Simulation Results

### Full ADC: Static & Dynamic Performance (Cadence Spectre, `gpdk090`)

<p align="center">
  <img src="docs/images/waveforms/spectre_full_adc_vin0p3.png" alt="Full ADC Transient Waveform (Vin = 0.3 V)" width="48%"/>
  <img src="docs/images/waveforms/spectre_top_plate_sine.png" alt="Top-Plate Voltage During Sine Conversion" width="48%"/>
</p>
<p align="center">
  <img src="docs/images/waveforms/spectre_static_64codes.png" alt="Static Test 64 DC Codes (0 LSB Error)" width="48%"/>
  <img src="docs/images/waveforms/spectre_dynamic_fft.png" alt="Dynamic 64-Point FFT (SNDR 37.42 dB, ENOB 5.92 bit)" width="48%"/>
</p>

### Process Corners (`NN`, `SS`, `FF`) & Power Breakdown

| Corner | SNDR (dB) | ENOB (bit) | SFDR (dBc) | Max `Ron` (`kΩ`) | Comp. Delay @ 4 mV | Total Power (µW) |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **NN (TT)** | 37.42 | 5.92 | 46.35 | 0.98 | 86 ps | **1.32 µW** |
| **SS** | 37.42 | 5.92 | 46.35 | 2.85 | 137 ps | **1.28 µW** |
| **FF** | 37.42 | 5.92 | 46.35 | 0.42 | 59 ps | **1.38 µW** |

<p align="center">
  <img src="docs/images/waveforms/ngspice_corners_nn_ss_ff.png" alt="Corner Comparison NN SS FF" width="48%"/>
  <img src="docs/images/waveforms/ngspice_total_power.png" alt="Total Power Breakdown" width="48%"/>
</p>

---

## Repository Structure

```text
6bit-SAR-ADC-gpdk090/
├── README.md
├── .gitignore
├── cadence/
│   ├── SAR66666/                  # Latest Cadence Virtuoso OA library (lock files cleaned)
│   └── SAR66/                     # Initial Cadence Virtuoso OA library
├── skill/
│   └── build_sar90.il             # Cadence SKILL script to auto-build all 14 cells & testbenches
├── scripts/
│   └── adc_post.py                # Python post-processing: static INL/DNL & FFT/SNDR/ENOB
├── verification/
│   ├── README.md                  # ngspice-42 standalone verification guide
│   ├── netlists/                  # SPICE netlists + PTM 90nm models (tt, ss, ff)
│   ├── results/                   # CSV simulation outputs
│   └── plots/                     # Verification plots
└── docs/
    ├── SAR_ADC_BareMetalTrio.pptx # 37-slide project presentation
    ├── SAR90_Easy_Build_Guide.pdf # Printable transistor-level build guide
    ├── SAR90_Easy_Build_Guide.html# Interactive HTML build guide
    └── images/
        ├── architecture/          # Block diagram, timing diagram, ideal conversion
        ├── schematics/            # All 14 Cadence schematic captures
        └── waveforms/             # Spectre & ngspice simulation waveforms
```

---

## Quick Start

### 1. Re-run Standalone SPICE Verification (`ngspice`)
```bash
cd verification/netlists
ngspice -b full_adc_tt_vin0.1.cir
ngspice -b full_adc_sine_tt.cir
```

### 2. Post-Process ADE / SPICE CSV Exports
```bash
python3 scripts/adc_post.py --help
```

### 3. Auto-Build Schematics in Cadence Virtuoso (Optional SKILL Flow)
In the Cadence Virtuoso CIW:
```lisp
load("skill/build_sar90.il")
sarBuildAll("SAR90" "gpdk090" "100n")
```
Or attach `cadence/SAR66666` directly in your `cds.lib`:
```text
DEFINE SAR66666 ./cadence/SAR66666
```

---

## Pushing to GitHub via CLI

```bash
cd 6bit-SAR-ADC-gpdk090
git init
git add .
git commit -m "Initial commit: 6-bit 1 MS/s SAR ADC in 90nm CMOS (gpdk090)"
git branch -M main
git remote add origin https://github.com/<your-username>/6bit-SAR-ADC-gpdk090.git
git push -u origin main
```
