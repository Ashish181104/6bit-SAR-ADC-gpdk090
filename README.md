
<p align="center">
  <img src="docs/images/banner.png" width="100%" alt="6-bit SAR ADC Project Banner">
</p>

<h1 align="center">6-Bit SAR ADC Design in 90nm CMOS</h1>

<h3 align="center">Transistor-Level Design | Cadence Virtuoso | 1 MS/s</h3>

<p align="center">
  <img src="https://img.shields.io/badge/Technology-90nm%20CMOS-00796B?style=for-the-badge">
  <img src="https://img.shields.io/badge/Resolution-6%20Bit-1565C0?style=for-the-badge">
  <img src="https://img.shields.io/badge/Sampling%20Rate-1%20MS%2Fs-6A1B9A?style=for-the-badge">
  <img src="https://img.shields.io/badge/EDA-Cadence%20Virtuoso-D84315?style=for-the-badge">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/SNDR-37.42%20dB-success">
  <img src="https://img.shields.io/badge/ENOB-5.92%20Bits-success">
  <img src="https://img.shields.io/badge/Power-1.32%20%C2%B5W-blue">
  <img src="https://img.shields.io/badge/Static%20Error-0%20LSB-brightgreen">
  <img src="https://img.shields.io/badge/License-MIT-lightgrey">
</p>

---

## Project Overview

This project presents the transistor-level design and simulation of a **6-bit Successive Approximation Register (SAR) ADC** using Cadence Virtuoso in a 90nm CMOS technology.

The design integrates a binary-weighted capacitive DAC, StrongARM comparator, SR latch, sampling switches and custom CMOS SAR control logic.

The ADC operates at a sampling rate of **1 MS/s** with an internal clock frequency of **8 MHz**.

### Key Highlights

- Complete transistor-level implementation.
- Custom-designed CMOS logic blocks.
- Binary-weighted capacitive DAC.
- Bottom-plate sampling technique.
- StrongARM dynamic comparator.
- Sequential SAR conversion logic.
- Static and dynamic performance analysis.
- Process-corner simulation.

---

## 3D Design & Simulation Showcase

<p align="center">
  <img src="docs/images/waveforms/spectre_full_adc_vin0p3.png" width="95%" alt="Complete ADC transient simulation">
</p>

<p align="center">
  <b>Full ADC Transient Response</b><br>
  <sub>Cadence Spectre simulation at Vin = 0.3 V. Output code: 010011 (Decimal 19).</sub>
</p>

---

## Performance Specifications

| Parameter | Specification |
|---|---|
| ADC Architecture | SAR ADC |
| Resolution | 6-bit |
| Number of Output Codes | 64 |
| Sampling Frequency | 1 MS/s |
| Internal Clock | 8 MHz |
| CMOS Technology | 90 nm |
| PDK | gpdk090 |
| Supply Voltage | 1.0 V |
| Reference Voltage | 1.0 V |
| Common Mode Voltage | 0.5 V |
| Total C-DAC Capacitance | 1.28 pF |
| Unit Capacitance | 20 fF |
| Conversion Time | 1 µs |
| Total Power (NN) | 1.32 µW |

---

## ADC Architecture

<p align="center">
  <img src="docs/images/architecture/binary_search_block_diagram.png" width="95%" alt="SAR ADC architecture">
</p>

### Functional Blocks

| Block | Function |
|---|---|
| Input Sampling | Samples the analog input signal |
| Sampling Switches | Control input and top-plate sampling |
| Capacitive DAC | Generates reference voltages for bit decisions |
| StrongARM Comparator | Compares the analog signals |
| SR Latch | Stores comparator decisions |
| SAR Bit Register | Stores individual conversion bits |
| SAR Logic | Controls sequential bit trials |
| Final SAR | Integrates all blocks into the complete ADC |

### Conversion Timing

<p align="center">
  <img src="docs/images/architecture/timing_diagram_1us.png" width="90%" alt="SAR ADC timing diagram">
</p>

**Conversion sequence:**

1. Input sampling and reset.
2. MSB-to-LSB successive bit trials.
3. Comparator decision and bit storage.
4. Final digital output readout.

Total conversion period: **1 µs (8 clock cycles).**

---

## Circuit Implementation

The complete ADC is constructed using custom transistor-level CMOS blocks in Cadence Virtuoso.

### Hierarchical Schematic Design

| Circuit Block | Cell Name | Implementation |
|---|---|---|
| Top-Level ADC | `Final_SAR` | Complete ADC integration |
| Inverter | `inv` | CMOS inverter |
| NAND Gate | `nand` | CMOS NAND |
| NOR Gate | `nor` | CMOS NOR |
| Switch | `switch` | CMOS switching circuit |
| Input Sampling | `tg_in` | Transmission gate |
| Top-Plate Switch | `s0_switch` | NMOS switch |
| Bottom-Plate Switch | `bps` | Capacitor switching |
| Capacitive DAC | `CDAC` | Binary-weighted capacitor array |
| Comparator | `strongarm` | StrongARM comparator |
| SR Latch | `sr_latch` | Cross-coupled NOR latch |
| Complete Comparator | `com` | Comparator with output buffers |
| SAR Register | `sar_bit` | Single-bit register |
| SAR Controller | `sar_logic` | Six-bit SAR control logic |

### Schematic Gallery

**1. Complete ADC Architecture**

<p align="center">
  <img src="docs/images/schematics/00_final_sar_top.png" width="95%">
</p>

**2. Capacitive DAC**

<p align="center">
  <img src="docs/images/schematics/08_cdac.png" width="85%">
</p>

**3. StrongARM Comparator**

<p align="center">
  <img src="docs/images/schematics/09_strongarm_comparator.png" width="85%">
</p>

**4. Complete Comparator**

<p align="center">
  <img src="docs/images/schematics/11_complete_comparator_com.png" width="85%">
</p>

**5. SAR Control Logic**

<p align="center">
  <img src="docs/images/schematics/13_sar_logic.png" width="95%">
</p>

<details>
<summary><b>View all individual circuit schematics</b></summary>

<p align="center">
  <img src="docs/images/schematics/01_inv.png" width="45%">
  <img src="docs/images/schematics/02_nand2.png" width="45%">
</p>

<p align="center">
  <img src="docs/images/schematics/03_nor2.png" width="45%">
  <img src="docs/images/schematics/04_switch_tg.png" width="45%">
</p>

<p align="center">
  <img src="docs/images/schematics/05_tg_in.png" width="45%">
  <img src="docs/images/schematics/06_s0_switch.png" width="45%">
</p>

<p align="center">
  <img src="docs/images/schematics/07_bps.png" width="45%">
  <img src="docs/images/schematics/10_sr_latch.png" width="45%">
</p>

<p align="center">
  <img src="docs/images/schematics/12_sar_bit.png" width="70%">
</p>

</details>

---

## Simulation & Results

### 1. Static Performance Analysis

The ADC was tested across all 64 digital output codes using DC input sweeps.

<kbd>Simulation Result: 0 LSB Maximum Error</kbd>

<p align="center">
  <img src="docs/images/waveforms/spectre_static_64codes.png" width="85%" alt="Static ADC transfer characteristic">
</p>

<p align="center">
  <img src="docs/images/waveforms/spectre_ade_parametric_setup.png" width="85%" alt="Cadence ADE parametric analysis">
</p>

### 2. Dynamic Performance Analysis

A coherent sinusoidal input was used to evaluate the dynamic performance of the ADC.

| Parameter | Result |
|---|---:|
| SNDR | 37.42 dB |
| ENOB | 5.92 bits |
| SFDR | 46.35 dBc |
| FFT Samples | 64 |
| Input Frequency | 109.375 kHz |
| Sampling Frequency | 1 MS/s |

<p align="center">
  <img src="docs/images/waveforms/spectre_dynamic_fft.png" width="85%" alt="Dynamic FFT analysis">
</p>

<p align="center">
  <img src="docs/images/waveforms/spectre_top_plate_sine.png" width="85%" alt="Top plate sine response">
</p>

### 3. Transient Simulation Results

The following input voltages were tested:

| Input Voltage | Expected Output | Simulated Output | Error |
|---|---|---|---|
| 0.1 V | 000110 | 000110 | 0 LSB |
| 0.3 V | 010011 | 010011 | 0 LSB |
| 0.5 V | 100000 | 100000 | 0 LSB |
| 0.9 V | 111001 | 111001 | 0 LSB |

<p align="center">
  <img src="docs/images/waveforms/spectre_bits_vin0p1.png" width="45%">
  <img src="docs/images/waveforms/spectre_bits_vin0p3.png" width="45%">
</p>

<p align="center">
  <img src="docs/images/waveforms/spectre_bits_vin0p5.png" width="45%">
  <img src="docs/images/waveforms/spectre_bits_vin0p9.png" width="45%">
</p>

### 4. Process Corner Analysis

The ADC performance was evaluated under three process conditions.

| Process Corner | SNDR | ENOB | SFDR |
|---|---:|---:|---:|
| NN | 37.42 dB | 5.92 | 46.35 dBc |
| SS | 37.42 dB | 5.92 | 46.35 dBc |
| FF | 37.42 dB | 5.92 | 46.35 dBc |

<p align="center">
  <img src="docs/images/waveforms/ngspice_corners_nn_ss_ff.png" width="80%" alt="Process corner comparison">
</p>

---

## Power Analysis

The simulated total power consumption at a 1 V supply is:

| Process Corner | Total Power |
|---|---:|
| NN | 1.32 µW |
| SS | 1.28 µW |
| FF | 1.38 µW |

<p align="center">
  <img src="docs/images/waveforms/ngspice_total_power.png" width="80%" alt="Power analysis">
</p>

---

## Tools & Technologies

| Category | Tools / Technologies |
|---|---|
| Circuit Design | Cadence Virtuoso |
| Circuit Simulation | Cadence Spectre |
| Technology | 90 nm CMOS (`gpdk090`) |
| Circuit Description | Transistor-level CMOS |
| Automation | Cadence SKILL |
| Programming | Python 3 |
| Data Analysis | NumPy |
| Modeling | 90 nm BSIM4 |

---

## Repository Structure

```text
SAR-ADC/
│
├── cadence/
│   ├── SAR66666/
│   └── SAR66/
│
├── skill/
│   └── build_sar90.il
│
├── scripts/
│   └── adc_post.py
│
├── verification/
│   ├── README.md
│   ├── netlists/
│   ├── results/
│   └── plots/
│
└── docs/
    ├── SAR90_Easy_Build_Guide.pdf
    ├── SAR90_Easy_Build_Guide.html
    │
    └── images/
        ├── banner.png
        ├── architecture/
        ├── schematics/
        └── waveforms/
```

---

## Future Improvements

- Post-layout simulation and parasitic extraction.
- Improved capacitor matching and comparator offset.
- On-chip clock and reference generation.
- Reduced switching energy through optimized DAC switching.
- Higher sampling frequency and conversion speed.

---

## References

1. B. Razavi, *Design of Analog CMOS Integrated Circuits*.
2. B. Razavi, *The StrongARM Latch Comparator*, IEEE Solid-State Circuits Magazine, 2015.
3. C.-C. Liu et al., *A 10-bit 50-MS/s SAR ADC With a Monotonic Capacitor Switching Procedure*, IEEE JSSC, 2010.
4. Cadence Virtuoso and Spectre Documentation.
5. Predictive Technology Model (PTM), 90 nm CMOS.

---

## Author

**Ashish Kumar Kashyap**

B.Tech – Electronics and Communication Engineering  
Motilal Nehru National Institute of Technology (MNNIT), Prayagraj

GitHub: [@Ashish181104](https://github.com/Ashish181104)

---

<p align="center">
  <b>Designed and Simulated using Cadence Virtuoso</b>
  <br>
  <sub>6-bit SAR ADC | 90nm CMOS | 1 MS/s</sub>
</p>

## License

This project is licensed under the MIT License.
