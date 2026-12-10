#!/usr/bin/env python3
"""
adc_post.py - post-processing for the 6-bit SAR ADC (Spice It Up 2026, Project B)

STATIC  (Task 7):  python3 adc_post.py static  static_NN.csv  [--label NN]
    CSV = 2 columns exported from ADE: x, code
    x may be the sweep index k (0..63) or the input voltage Vin in volts.
    Expression used in ADE:  value(VT("/vcode") 0.95u)   (plotted vs k)

DYNAMIC (Task 8):  python3 adc_post.py dynamic dyn_NN.csv [--t0 0.95e-6] [--label NN]
    CSV = 2 columns: time, vcode  (waveform exported from the viewer), OR
          1 column with the 64 output codes.
    Code of conversion n is read at t0 + n*1us  (n = 0..63).

Outputs: printed results + PNG plots next to the CSV.
pip install numpy matplotlib
"""
import sys, os, argparse, csv
import numpy as np

N_BITS, VREF = 6, 1.0
LSB = VREF / 2**N_BITS              # 15.625 mV
FS, NPTS, FIN_BIN = 1e6, 64, 7      # fin = 7/64 * 1 MHz = 109.375 kHz


def read_csv(path):
    rows = []
    with open(path, newline="") as f:
        for r in csv.reader(f):
            try:
                vals = [float(c) for c in r if c.strip() != ""]
            except ValueError:
                continue                      # header / text lines
            if vals:
                rows.append(vals)
    if not rows:
        sys.exit(f"No numeric data in {path}")
    return np.array(rows, dtype=float)


def plot(path, make):
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except ImportError:
        print("(matplotlib not installed - skipping plot)")
        return
    make(plt)
    plt.tight_layout()
    plt.savefig(path, dpi=150)
    plt.close("all")
    print("plot ->", path)


def static(path, label):
    d = read_csv(path)
    x, code = d[:, 0], np.rint(d[:, 1]).astype(int)
    k = np.rint(x / LSB - 0.5).astype(int) if x.max() < 2 else np.rint(x).astype(int)
    vin = (k + 0.5) * LSB
    ideal = np.floor(vin / LSB).astype(int)          # = k
    err = code - ideal
    missing = sorted(set(range(2**N_BITS)) - set(code.tolist()))
    print(f"[{label}] STATIC  points={len(k)}")
    print(f"  max |code error| = {np.abs(err).max()} LSB   (spec NN <= 1, corners <= 2)")
    print(f"  error range      = {err.min()} .. {err.max()} LSB")
    print(f"  missing codes    = {missing if missing else 'none'}")
    bad = [(int(a), int(b), int(c)) for a, b, c in zip(k, code, err) if c != 0]
    if bad:
        print("  (k, code, error) where error != 0:", bad)
    base = os.path.splitext(path)[0]

    def mk(plt):
        fig, ax = plt.subplots(2, 1, figsize=(7, 6), sharex=True)
        ax[0].step(vin * 1e3, code, where="mid", label="ADC code")
        ax[0].plot(vin * 1e3, ideal, "--", lw=1, label="ideal floor(Vin/LSB)")
        ax[0].set_ylabel("output code"); ax[0].legend(); ax[0].grid(alpha=.3)
        ax[0].set_title(f"Static transfer ({label})")
        ax[1].stem(vin * 1e3, err)
        ax[1].set_ylabel("code error [LSB]"); ax[1].set_xlabel("Vin [mV]"); ax[1].grid(alpha=.3)
    plot(base + "_static.png", mk)


def dynamic(path, label, t0):
    d = read_csv(path)
    if d.shape[1] == 1 or d.shape[0] == NPTS:
        codes = np.rint(d[:NPTS, -1]).astype(int)
    else:
        t, v = d[:, 0], d[:, 1]
        ts = t0 + np.arange(NPTS) / FS
        if ts[-1] > t[-1]:
            sys.exit(f"Simulation too short: need data up to {ts[-1]*1e6:.2f} us")
        codes = np.rint(np.interp(ts, t, v)).astype(int)
    if len(codes) != NPTS:
        sys.exit(f"Need {NPTS} codes, got {len(codes)}")
    X = np.abs(np.fft.rfft(codes - codes.mean()))**2      # rectangular window
    X[0] = 0                                              # DC excluded
    sig = X[FIN_BIN]
    noise = X[1:].sum() - sig                             # all other bins incl. harmonics
    sndr = 10 * np.log10(sig / noise)
    enob = (sndr - 1.76) / 6.02
    print(f"[{label}] DYNAMIC  fin bin = {FIN_BIN} of {NPTS}")
    print("  codes:", codes.tolist())
    print(f"  SNDR = {sndr:.2f} dB   ENOB = {enob:.2f} bit   (spec NN >= 34 dB / 5.5 b, corners >= 31 dB / 5.0 b)")
    print("  ideal 6-bit ADC on this exact test: 35.9 .. 39.9 dB (depends on sine phase; ~38.4 dB typical)")
    base = os.path.splitext(path)[0]
    PdB = 10 * np.log10(np.maximum(X, 1e-12) / sig)

    def mk(plt):
        fig, ax = plt.subplots(2, 1, figsize=(7, 6))
        ax[0].step(np.arange(NPTS), codes, where="mid"); ax[0].grid(alpha=.3)
        ax[0].set_xlabel("sample n"); ax[0].set_ylabel("code"); ax[0].set_title(f"64 output codes ({label})")
        f = np.arange(len(X)) * FS / NPTS / 1e3
        ax[1].stem(f[1:], PdB[1:], bottom=-80)
        ax[1].set_xlabel("frequency [kHz]"); ax[1].set_ylabel("dBc"); ax[1].set_ylim(-80, 5); ax[1].grid(alpha=.3)
        ax[1].set_title(f"FFT: SNDR = {sndr:.2f} dB, ENOB = {enob:.2f} bit")
    plot(base + "_fft.png", mk)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("mode", choices=["static", "dynamic"])
    ap.add_argument("csv")
    ap.add_argument("--label", default="NN")
    ap.add_argument("--t0", type=float, default=0.95e-6, help="read time of conversion 0 [s]")
    a = ap.parse_args()
    static(a.csv, a.label) if a.mode == "static" else dynamic(a.csv, a.label, a.t0)
