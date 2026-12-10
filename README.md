
<p align="center"><img src="docs/images/banner.png" alt="6-bit 1 MS/s SAR ADC in 90 nm CMOS" width="100%"></p>

# 6-bit 1 MS/s SAR ADC in 90 nm CMOS (`gpdk090`)

![PDK: gpdk090 90 nm](https://img.shields.io/badge/PDK-gpdk090%2090nm-1e7a72)
![Simulation: Spectre + ngspice-42](https://img.shields.io/badge/sim-Cadence%20Spectre%20%2B%20ngspice--42-2f5d9e)
![Static error: 0 LSB · 0 missing codes](https://img.shields.io/badge/static%20error-0%20LSB%20%E2%80%A2%200%20missing%20codes-brightgreen)
![SNDR: 37.42 dB · ENOB: 5.92 bit](https://img.shields.io/badge/SNDR-37.42%20dB%20%7C%20ENOB%205.92%20bit-brightgreen)
![Power: 1.32 µW @ 1 V](https://img.shields.io/badge/power-1.32%20%C2%B5W%20%40%201%20V-blue)
![License: MIT](https://img.shields.io/badge/license-MIT-lightgrey)

**A transistor-level 6-bit SAR ADC implemented and verified in 90 nm CMOS.**

This project develops a complete **Successive Approximation Register (SAR) Analog-to-Digital Converter** operating at **1 MS/s** (8 MHz internal SAR clock) in **90 nm CMOS (`gpdk090`)**. It uses **bottom-plate sampling**, a **1.28 pF binary-weighted C-DAC** (`Cu = 20 fF`), a **clocked StrongARM comparator with SR latch**, and custom **static/dynamic CMOS SAR logic**, achieving **0 LSB static error**, **37.42 dB SNDR (5.92-bit ENOB)**, and **1.32 µW** total power across `NN`, `SS`, and `FF` corners.

<p align="center">
  <img src="docs/images/waveforms/spectre_full_adc_vin0p3.png" alt="Cadence Spectre: Full SAR ADC transient conversion at Vin = 0.3 V" width="900">
  <br><sub>Cadence Spectre transient simulation: two consecutive 1 µs conversions at <code>Vin = 0.3 V</code> resolving cleanly to <code>010011</code> (decimal 19, 0 LSB error).</sub>
</p>

**Author:** Ashish Kumar Kashyap (`Ashish181104`)  
**Technology:** Cadence `gpdk090` (90 nm CMOS, `VDD = VREF = 1.0 V`, `VCM = 0.5 V`, `L = 100 nm`)  
**Languages & Formats:** Cadence Virtuoso OpenAccess schematics, Cadence SKILL (`build_sar90.il`), SPICE netlists (PTM 90 nm BSIM4), Python 3 (post-processing)  
**Tools:** Cadence Virtuoso / Spectre (ADE L & Parametric Analysis), ngspice-42, Python 3 (`numpy`)

---

## Project snapshot

| Parameter | Value |
|---|---:|
| Architecture | SAR, binary-weighted capacitive DAC |
| Resolution | 6 bit (64 output codes) |
| Conversion rate | 1 MS/s |
| Internal SAR clock | 8 MHz |
| Supply / reference | 1.0 V |
| C-DAC | 1.28 pF, `Cu = 20 fF` |
| CMOS technology | 90 nm (`gpdk090`) |
| Main design environment | Cadence Virtuoso / Spectre |

> **At a glance:** The design combines bottom-plate sampling, a StrongARM comparator, an SR latch, and custom SAR control logic. The results below are schematic-level simulations; post-layout extraction has not yet been performed.

---

## Contents

1. [Results at a glance](#results-at-a-glance)
2. [Architecture](#architecture)
3. [Charge redistribution and worked example](#charge-redistribution-and-worked-example)
4. [Signal dictionary](#signal-dictionary)
5. [Building blocks (bottom-up hierarchy)](#building-blocks-bottom-up-hierarchy)
6. [Simulation results (Cadence Spectre)](#simulation-results-cadence-spectre)
7. [Standalone verification (ngspice-42)](#standalone-verification-ngspice-42)
8. [Repository layout](#repository-layout)
9. [Limitations and future work](#limitations-and-future-work)
10. [References](#references)

---

## 1. Results at a glance

| Item | Result |
|---|---|
| Resolution & LSB | **6 bit** (64 codes, `1 LSB = 1 V / 64 = 15.625 mV`) |
| Sample rate & clock | **1 MS/s** (`1 µs` conversion = 8 cycles × `125 ns` at `8 MHz`) |
| Static performance | **0 LSB max code error**, **0 missing codes** across all 64 DC inputs (`Vin = (k + 0.5)·LSB`) |
| Dynamic performance | **SNDR = 37.42 dB**, **ENOB = 5.92 bit**, **SFDR = 46.35 dBc** (0.28 dB below ideal 37.70 dB) |
| Process corners (`NN / SS / FF`) | **37.42 dB SNDR / 5.92-bit ENOB** identical across all 3 corners |
| Total power (`VDD = 1.0 V`) | **1.32 µW** (NN), **1.28 µW** (SS), **1.38 µW** (FF) — spec ≤ 100 µW |
| Block-level verification | **14 / 14** unit and system tests pass in Cadence Spectre and ngspice-42 |
| Conversion latency | **879 ns** settling (last bit decided inside the 8-cycle `1 µs` frame; readout at `0.95 µs`) |

---

## 2. Architecture

<p align="center"><img src="docs/images/architecture/binary_search_block_diagram.png" alt="6-bit SAR ADC architecture block diagram" width="900"></p>

| # | Cell | Role |
|---|---|---|
| 1 | `Final_SAR` | Top-level SAR ADC wiring `tg_in`, `s0_switch`, `CDAC`, `com`, and `sar_logic` |
| 2 | `tg_in` | Wide CMOS input sampling transmission gate (`N 4u / P 8u`, `Ron,max = 0.98 kΩ`) |
| 3 | `s0_switch` | Top-plate NMOS switch (`2u / 100n`) resetting `TOP` to `VCM = 0.5 V` during sampling |
| 4 | `bps` | Bottom-plate switch per bit: selects `BUS` (sample), `VREF` (bit = 1), or `GND` (bit = 0) |
| 5 | `CDAC` | 6-bit binary-weighted capacitor array (`640f, 320f, 160f, 80f, 40f, 20f` + `20f` dummy = `1.28 pF`) |
| 6 | `strongarm` | Clocked StrongARM dynamic comparator (`86 ps` delay at `ΔV = 4 mV`, zero static current) |
| 7 | `sr_latch` | Cross-coupled NOR2 SR latch holding the comparator decision during StrongARM reset |
| 8 | `com` | Complete comparator: `strongarm` + 2 equal-load inverter buffers + `sr_latch` |
| 9 | `sar_bit` | Single-bit SAR register cell (trial, latch, clear, and reset via 2 switches, 2 inverters, 2 NANDs) |
| 10 | `sar_logic` | 6 × `sar_bit` cells controlled by trial pulses `T5…T0`, comparator `CMP`, and `RSTB` |
| 11 | `inv`, `nand`, `nor`, `switch` | Custom-sized 90 nm CMOS standard cells (`L = 100 nm`) |

### 8 clock cycles per conversion (`1 µs`)

[docs/images/architecture/timing_diagram_1us.png]

`1 (sampling + reset) + 6 (MSB-to-LSB bit trials T5…T0) + 1 (code readout at 0.95 µs) = 8 cycles × 125 ns = 1 µs`.

### Circuit techniques used

| Technique | Where | Why |
|---|---|---|
| Bottom-plate sampling (`PHIS0` opens 2 ns before `PHIS`) | `s0_switch` + `tg_in` | Fixes charge on `TOP` first (`−0.49 mV = −0.03 LSB` injection), preventing signal-dependent error |
| Equal-load buffer inverters before SR latch | `com` | Balances capacitive load on `OUTP` and `OUTM` to eliminate comparator kickback/offset hysteresis |
| Dummy unit capacitor (`20 fF`) | `CDAC` | Makes total capacitance `64·Cu = 1.28 pF` (exact power of 2), giving `1 LSB = VREF / 64` |
| Single-NMOS top-plate switch | `s0_switch` | `TOP` is always near `VCM = 0.5 V`, so one `2 µm` NMOS gives low `Ron` with minimal capacitance |
| `skipdc = yes` in corner transient runs | Spectre ADE | Ensures latches settle cleanly during start-up at `SS` corner without DC convergence stalls |

---

## 3. Charge redistribution and worked example

During sampling, `TOP` is held at `VCM` while the bottom plates charge to `VIN`. Once `PHIS0` and `PHIS` open, total charge on `TOP` is conserved, so during each bit trial the top-plate voltage `Vx` follows:

$$V_x = V_{\text{cm}} - V_{\text{in}} + V_{\text{dac}}, \qquad V_{\text{dac}} = V_{\text{ref}} \cdot \frac{\sum_{i=0}^{5} B_i C_i}{C_{\text{tot}}}$$

where $C_i \in \{32, 16, 8, 4, 2, 1\}\,C_u$ and $C_{\text{tot}} = 64\,C_u$. The comparator keeps the trial bit (`Q = 1`) whenever $V_x < V_{\text{cm}}$.

Example: `Vin = 0.1 V` → expected code **6** (`000110`, since `6 × 15.625 mV = 93.75 mV ≤ 0.1 V < 109.375 mV`):

| Trial | Bit weight (`Vdac`) | `Vx` (V) | `Vx < 0.5 V`? | Decision |
| :---: | :---: | :---: | :---: | :---: |
| `B5` | 0.500000 | 0.900000 | No | `0` (clear) |
| `B4` | 0.250000 | 0.650000 | No | `0` (clear) |
| `B3` | 0.125000 | 0.525000 | No | `0` (clear) |
| `B2` | 0.062500 | 0.462500 | **Yes** | **`1` (keep)** |
| `B1` | 0.093750 | 0.493750 | **Yes** | **`1` (keep)** |
| `B0` | 0.109375 | 0.509375 | No | `0` (clear) |

<p align="center">
  <img src="docs/images/architecture/ideal_conversion_hand_calc.png" alt="Ideal binary search conversion for Vin = 0.1 V" width="800">
  <br><sub>Hand-calculated <code>TOP</code> voltage trajectory and bit decisions for <code>Vin = 0.1 V</code> — matched bit-for-bit in Spectre.</sub>
</p>

---

## 4. Signal dictionary

| Signal | Type | Description |
|---|---|---|
| `VIN` | Analog in | Input voltage to convert (`0 – 1 V`) |
| `VREF` / `VCM` | Supply / Ref | `1.0 V` DAC reference / `0.5 V` comparator & top-plate common mode |
| `BUS` | Analog | Shared bottom-plate bus carrying `VIN` during sampling |
| `TOP` | Analog | Common top plate of the 6-bit C-DAC (`Vx`) |
| `PHIS` / `PHISB` | Clock | Sampling phase (`127 ns` high every `1 µs`) and its complement |
| `PHIS0` | Clock | Controls `s0_switch` (`TOP → VCM`); opens `2 ns` before `PHIS` (`125 ns` high) |
| `CLK` (`CLKC`) | Clock | Comparator clock (`8 MHz`, `125 ns` period, `55 ns` high, `63.5 ns` delay) |
| `T5 … T0` | Digital | Sequential `125 ns` trial pulses (`MSB` first) |
| `CMP` | Digital | Comparator decision (`1` = keep bit, `0` = clear bit) |
| `RSTB` | Digital | Active-low reset of all SAR bits (`= PHISB`) |
| `B5 … B0` | Digital out | 6-bit output code and C-DAC bottom-plate switch control |

---

## 5. Building blocks (bottom-up hierarchy)

| Block | Cell(s) | Sizing (`L = 100 nm`) & Key Metric | Schematic |
|---|---|---|---|
| Top level | `Final_SAR` | Full 6-bit SAR ADC loop | [00_final_sar_top.png](docs/images/schematics/00_final_sar_top.png) |
| Logic gates | `inv`, `nand`, `nor` | `inv` (`P 1u / N 500n`), `nand` (`1u`), `nor` (`P 2u / N 500n`) | [inv](docs/images/schematics/01_inv.png) · [nand2](docs/images/schematics/02_nand2.png) · [nor2](docs/images/schematics/03_nor2.png) |
| Switches | `switch`, `tg_in`, `s0_switch` | `tg_in` (`N 4u / P 8u`, `Ron ≤ 0.98 kΩ`), `s0_switch` (`N 2u`) | [switch](docs/images/schematics/04_switch_tg.png) · [tg_in](docs/images/schematics/05_tg_in.png) · [s0_switch](docs/images/schematics/06_s0_switch.png) |
| DAC & switch | `bps`, `CDAC` | `640f…20f` + `20f` dummy (`1.28 pF`, `15.625 mV/LSB`) | [bps](docs/images/schematics/07_bps.png) · [CDAC](docs/images/schematics/08_cdac.png) |
| Comparator | `strongarm`, `sr_latch`, `com` | `86 ps` decision delay @ `ΔV = 4 mV`, `0.28 µW` @ `8 MHz` | [strongarm](docs/images/schematics/09_strongarm_comparator.png) · [sr_latch](docs/images/schematics/10_sr_latch.png) · [com](docs/images/schematics/11_complete_comparator_com.png) |
| SAR register | `sar_bit`, `sar_logic` | 6-bit trial/latch/reset register | [sar_bit](docs/images/schematics/12_sar_bit.png) · [sar_logic](docs/images/schematics/13_sar_logic.png) |

<details>
<summary>View top-level schematic and key sub-block captures inline</summary>

<p align="center">
  <img src="docs/images/schematics/00_final_sar_top.png" alt="Final_SAR Top Level" width="48%">
  <img src="docs/images/schematics/08_cdac.png" alt="CDAC Schematic" width="48%">
</p>
<p align="center">
  <img src="docs/images/schematics/11_complete_comparator_com.png" alt="Complete Comparator Schematic" width="48%">
  <img src="docs/images/schematics/13_sar_logic.png" alt="SAR Logic Schematic" width="48%">
</p>

</details>

---

## 6. Simulation results (Cadence Spectre)

### 1. Static linearity: 64 DC inputs, 0 LSB error

Sweeping `vdcin` across all 64 mid-step voltages `Vin,k = (k + 0.5)·LSB` (`7.8125 mV` to `992.1875 mV` in `15.625 mV` steps) and sampling the output code at `0.95 µs` yields **0 LSB error** and **0 missing codes**.

<p align="center">
  <img src="docs/images/waveforms/spectre_static_64codes.png" alt="Static 64-code transfer curve and 0 LSB error" width="48%">
  <img src="docs/images/waveforms/spectre_ade_parametric_setup.png" alt="ADE Parametric Analysis setup" width="48%">
</p>

### 2. Dynamic performance: 64-point coherent FFT (`SNDR = 37.42 dB`, `ENOB = 5.92 bit`)

With a coherent full-scale sine input `0.5 + 0.49·sin(2π·109.375 kHz·t)` (7 cycles in 64 samples at `1 MS/s`), the 64-point rectangular-window FFT achieves **37.42 dB SNDR**, **5.92-bit ENOB**, and **46.35 dBc SFDR**.

<p align="center">
  <img src="docs/images/waveforms/spectre_dynamic_fft.png" alt="Dynamic 64-point FFT in Spectre" width="48%">
  <img src="docs/images/waveforms/spectre_top_plate_sine.png" alt="Top-plate voltage during 64-sample sine conversion" width="48%">
</p>

### 3. Process corners (`NN`, `SS`, `FF`)

| Corner | SINAD (dB) | ENOB (bit) | SFDR (dBc) | Spec (corners) | Status |
| :---: | :---: | :---: | :---: | :---: | :---: |
| **NN** | 37.42 | 5.92 | 46.35 | ≥ 31 dB / ≥ 5.0 bit | **Pass** |
| **SS** | 37.42 | 5.92 | 46.35 | ≥ 31 dB / ≥ 5.0 bit | **Pass** |
| **FF** | 37.42 | 5.92 | 46.35 | ≥ 31 dB / ≥ 5.0 bit | **Pass** |

All 64 output codes match identically across `NN`, `SS`, and `FF` because corner shifts in internal node voltages remain far below a `15.625 mV` LSB boundary.

<details>
<summary>Individual DC input waveforms (0.1 V, 0.3 V, 0.5 V, 0.9 V) and block-level Spectre checks</summary>

| `Vin` | Ideal Code | Simulated Code | Error |
| :---: | :---: | :---: | :---: |
| `0.1 V` | `6` | `000110` (`6`) | `0 LSB` |
| `0.3 V` | `19` | `010011` (`19`) | `0 LSB` |
| `0.5 V` | `32` | `100000` (`32`) | `0 LSB` |
| `0.9 V` | `57` | `111001` (`57`) | `0 LSB` |

<p align="center">
  <img src="docs/images/waveforms/spectre_bits_vin0p1.png" alt="Vin = 0.1 V" width="48%">
  <img src="docs/images/waveforms/spectre_bits_vin0p3.png" alt="Vin = 0.3 V" width="48%">
</p>
<p align="center">
  <img src="docs/images/waveforms/spectre_bits_vin0p5.png" alt="Vin = 0.5 V" width="48%">
  <img src="docs/images/waveforms/spectre_bits_vin0p9.png" alt="Vin = 0.9 V" width="48%">
</p>

</details>

---

## 7. Standalone verification (`ngspice-42`)

Every sub-block and the full ADC were also cross-verified in **ngspice-42** with PTM 90 nm BSIM4 models (`tt`, `ss`, `ff` corners with `Vth ±45–50 mV` and mobility `∓10–15 %`):

| Test | NN | SS | FF | Spec | Status |
|---| :---: | :---: | :---: | :---: | :---: |
| `tg_in` max `Ron` (`0–1 V`) | `0.98 kΩ` | `2.85 kΩ` | `0.42 kΩ` | `≤ 8 kΩ` | **Pass** |
| `tg_in` tracking error @ `125 ns` | `< 1 µV` | `5.8 µV` | `< 1 µV` | `≤ 7.8 mV` | **Pass** |
| `s0_switch` charge injection | `0.03 LSB` | `0.03 LSB` | `0.03 LSB` | `≤ 1 LSB` | **Pass** |
| Comparator delay @ `ΔV = 4 mV` | `86 ps` | `137 ps` | `59 ps` | `≤ 30 ns` | **Pass** |
| **Total ADC power** | **`1.32 µW`** | **`1.28 µW`** | **`1.38 µW`** | `≤ 100 / 150 µW` | **Pass** |

<p align="center">
  <img src="docs/images/waveforms/ngspice_corners_nn_ss_ff.png" alt="ngspice corner comparison NN SS FF" width="48%">
  <img src="docs/images/waveforms/ngspice_total_power.png" alt="ngspice total power breakdown" width="48%">
</p>

---

## 8. Repository layout

For a step-by-step transistor-level implementation walkthrough, see **[`SAR90_Easy_Build_Guide.pdf`](docs/SAR90_Easy_Build_Guide.pdf)** or the interactive **[HTML build guide](docs/SAR90_Easy_Build_Guide.html)**. The `skill/build_sar90.il` script is provided for automated schematic and testbench generation.

```text
cadence/
  SAR66666/           Latest Cadence Virtuoso OpenAccess library (all 14 cells)
  SAR66/              Initial Cadence Virtuoso OpenAccess library
skill/
  build_sar90.il      Cadence SKILL script to auto-draw all schematics & testbenches
scripts/
  adc_post.py         Python post-processing for static error and FFT/SNDR/ENOB
verification/
  README.md           ngspice-42 standalone verification notes
  netlists/           Full-ADC and block SPICE netlists + PTM 90 nm models (tt, ss, ff)
  results/            CSV outputs across corners (static, dynamic, C-DAC, Ron)
  plots/              Generated verification plots
docs/
  SAR90_Easy_Build_Guide.pdf   Printable transistor-level build guide
  SAR90_Easy_Build_Guide.html  Interactive HTML build guide
  images/banner.png            Project banner
  images/architecture/         Block diagram, timing diagram, hand-calculation plot
  images/schematics/           All 14 Cadence schematic captures
  images/waveforms/            Spectre & ngspice simulation screenshots and plots
```

---

## 9. Limitations and future work

The performance figures in this README are the reported simulation results for the stated setup and models. They should be interpreted as **pre-layout results**, not silicon measurements.

- **Pre-layout only:** Results are schematic-level (`gpdk090` + PTM 90 nm); post-layout parasitic extraction (PEX) of the C-DAC routing and comparator matching has not been run yet.
- **Ideal clock & reference sources:** `VDD`, `VREF`, `VCM`, `CLK`, and `T5…T0` are driven by ideal `vpulse`/`vdc` sources in the testbench; an on-chip ring/shift-register phase generator and reference buffer are the natural next step.
- **Dynamic power & Fmax:** Extending the clock above 8 MHz or adding monotonic/split-capacitor switching can further reduce C-DAC switching energy.

---

## 10. References

- B. Razavi, *Design of Analog CMOS Integrated Circuits* & *The StrongARM Latch Comparator* (IEEE SSC Magazine, 2015)
- C.-C. Liu et al., "A 10-bit 50-MS/s SAR ADC With a Monotonic Capacitor Switching Procedure", *IEEE JSSC* 45(4), 2010
- Cadence `gpdk090` PDK Documentation & Spectre Circuit Simulator Reference
- Predictive Technology Model (PTM) 90 nm Bulk CMOS BSIM4 Models

## License

MIT — © 2026 Ashish Kumar Kashyap.
