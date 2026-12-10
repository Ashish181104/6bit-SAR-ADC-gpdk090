Verification of the SAR90 design (done before delivery)
Simulator: ngspice-42, transistor models: PTM 90 nm bulk (BSIM4), VDD = 1 V.
Corners: tt = PTM as published; ss / ff = Vth +/-45 mV, mobility -/+10 %.
Netlists here are the exact circuits in the guide (same sizes and wiring).
Re-run one:   cd netlists ; ngspice -b full_adc_tt_vin0.1.cir
results/: static_{tt,ss,ff}.csv (k, code), dyn_codes_*.csv (64 codes), cdac.csv, ron_*.csv
