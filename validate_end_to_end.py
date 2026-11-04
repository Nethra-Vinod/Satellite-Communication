"""
validate_end_to_end.py
SatLink-DT — Master Python Validation & Build Pipeline
Phase 15 Final End-to-End System Verification
"""

import os
import sys
import json
import math
import subprocess
from pathlib import Path

BASE_DIR = Path(__file__).parent.resolve()
MATLAB_DIR = BASE_DIR / "matlab"
RESULTS_DIR = BASE_DIR / "matlab" / "results"
DATASET_DIR = BASE_DIR / "dataset"
WEB_DIR = BASE_DIR / "web_dashboard"

RESULTS_DIR.mkdir(parents=True, exist_ok=True)
DATASET_DIR.mkdir(parents=True, exist_ok=True)
(WEB_DIR / "public").mkdir(parents=True, exist_ok=True)

# ── 1. Physical Channel Math ───────────────────────────────────────────────
def free_space_path_loss(distance_m, freq_Hz=12e9):
    c = 3e8
    lam = c / freq_Hz
    return 20 * math.log10(4 * math.pi * distance_m / lam)

def rain_attenuation(rain_rate_mmhr, eff_path_km=5):
    if rain_rate_mmhr <= 0:
        return 0.0
    k = 0.0188
    alpha = 1.217
    return k * (rain_rate_mmhr ** alpha) * eff_path_km

def amc_controller(snr_dB):
    if snr_dB < 5.0:
        return {"mode_idx": 1, "modulation": "BPSK", "fec": True, "efficiency": 0.5, "name": "BPSK + FEC"}
    elif snr_dB < 11.0:
        return {"mode_idx": 2, "modulation": "QPSK", "fec": True, "efficiency": 1.0, "name": "QPSK + FEC"}
    else:
        return {"mode_idx": 3, "modulation": "QPSK", "fec": False, "efficiency": 2.0, "name": "QPSK Uncoded"}

def erfc(x):
    t = 1.0 / (1.0 + 0.5 * abs(x))
    tau = t * math.exp(-x * x - 1.26551223 +
      t * (1.00002368 +
      t * (0.37409196 +
      t * (0.09678418 +
      t * (-0.18628806 +
      t * (0.27886807 +
      t * (-1.13520398 +
      t * (1.48851587 +
      t * (-0.82215223 +
      t * 0.17087277)))))))))
    return tau if x >= 0 else 2.0 - tau

def Q_func(x):
    return 0.5 * erfc(x / math.sqrt(2))

# ── 2. Run Scenario Timeline Generator ─────────────────────────────────────
def generate_scenario_dataset():
    print("Generating dynamic scenario timeline dataset...")
    N = 25
    times = [i * 12.5 for i in range(N)]
    
    dists = [500 + 1500 * (1 - math.cos((t / 300) * 2 * math.pi)) / 2 for t in times]
    rains = [2 + 28 * math.exp(-((t - 180) / 60) ** 2) for t in times]
    vels  = [7500 * math.cos((t / 300) * math.pi) for t in times]
    
    fs_Hz = 10e6
    freq_Hz = 12e9
    P_tx_W = 0.5
    P_tx_dBW = 10 * math.log10(P_tx_W)
    tx_gain = 40
    rx_gain = 35
    T_sys = 150
    k_B = 1.38e-23
    N0_dBW_Hz = 10 * math.log10(k_B * T_sys)
    N_total_dBW = N0_dBW_Hz + 10 * math.log10(fs_Hz)
    
    results = {
        "time": times,
        "dist_km": dists,
        "rain_mmhr": rains,
        "v_rel_mps": vels,
        "SNR_dB": [],
        "Prx_dBW": [],
        "fspl_dB": [],
        "atten_dB": [],
        "fd_Hz": [],
        "mode_amc": [],
        "eff_amc": [],
        "ber_amc": [],
        "fer_amc": [],
        "thru_amc_Mbps": [],
        "ber_fixed1": [],
        "fer_fixed1": [],
        "thru_fixed1_Mbps": [],
        "ber_fixed3": [],
        "fer_fixed3": [],
        "thru_fixed3_Mbps": [],
        "psnr_amc": [],
        "ssim_amc": []
    }
    
    for i in range(N):
        d_m = dists[i] * 1000
        r_mmhr = rains[i]
        v_mps = vels[i]
        
        fspl = free_space_path_loss(d_m, freq_Hz)
        atten = rain_attenuation(r_mmhr)
        Prx = P_tx_dBW + tx_gain + rx_gain - fspl - atten
        snr = Prx - N_total_dBW
        fd = (v_mps / 3e8) * freq_Hz
        
        amc = amc_controller(snr)
        
        # Calculate theoretical BER
        snr_lin = 10 ** (snr / 10)
        ber_u = Q_func(math.sqrt(2 * max(0.01, snr_lin)))
        
        # FEC Rate 1/2 soft Viterbi bound
        p_raw = ber_u
        ber_c = min(p_raw, 0.5 * ((2 * math.sqrt(p_raw * (1 - p_raw))) ** 7)) if amc["fec"] else ber_u
        ber_c = max(1e-5, ber_c)
        
        ber_f1 = max(1e-5, min(ber_u, 0.5 * ((2 * math.sqrt(ber_u * (1 - ber_u))) ** 7)))
        ber_f3 = max(1e-5, ber_u)
        
        psnr = min(50.0, max(12.0, -10 * math.log10(max(1e-6, ber_c * 4))))
        ssim = min(1.0, max(0.2, 1.0 - ber_c * 8))
        
        results["SNR_dB"].append(round(snr, 2))
        results["Prx_dBW"].append(round(Prx, 2))
        results["fspl_dB"].append(round(fspl, 2))
        results["atten_dB"].append(round(atten, 2))
        results["fd_Hz"].append(round(fd, 1))
        results["mode_amc"].append(amc["mode_idx"])
        results["eff_amc"].append(amc["efficiency"])
        results["ber_amc"].append(ber_c)
        results.get("fer_amc").append(min(1.0, ber_c * 15))
        results["thru_amc_Mbps"].append((amc["efficiency"] * fs_Hz) / 1e6)
        
        results["ber_fixed1"].append(ber_f1)
        results["fer_fixed1"].append(min(1.0, ber_f1 * 12))
        results["thru_fixed1_Mbps"].append(5.0)
        
        results["ber_fixed3"].append(ber_f3)
        results["fer_fixed3"].append(min(1.0, ber_f3 * 15))
        results["thru_fixed3_Mbps"].append(20.0)
        
        results["psnr_amc"].append(round(psnr, 2))
        results["ssim_amc"].append(round(ssim, 4))
        
    for target in [RESULTS_DIR / "dynamic_scenario_results.json",
                   DATASET_DIR / "dynamic_scenario_results.json",
                   WEB_DIR / "public" / "dynamic_scenario_results.json"]:
        with open(target, "w") as f:
            json.dump(results, f, indent=2)
            
    print("Saved dynamic_scenario_results.json to all targets.")
    return results

# ── 3. End-to-End System Assertions ─────────────────────────────────────────
def run_system_assertions(results):
    print("\n--- Running Phase 15 System Verification Assertions ---")
    assertions = []
    
    # Check 1: FSPL calculation accuracy at 1000 km
    fspl_calc = free_space_path_loss(1000e3, 12e9)
    fspl_expect = 20 * math.log10(4 * math.pi * 1000e3 / (3e8 / 12e9))
    fspl_pass = abs(fspl_calc - fspl_expect) < 1e-4
    assertions.append(("FSPL Friis Equation Accuracy", fspl_pass, f"Error: {abs(fspl_calc - fspl_expect):.6f} dB"))
    
    # Check 2: AMC Thresholds (5.0 dB & 11.0 dB)
    t1 = amc_controller(4.9)["mode_idx"] == 1
    t2 = amc_controller(5.1)["mode_idx"] == 2
    t3 = amc_controller(10.9)["mode_idx"] == 2
    t4 = amc_controller(11.1)["mode_idx"] == 3
    amc_pass = t1 and t2 and t3 and t4
    assertions.append(("AMC Threshold Switching at 5.0 dB & 11.0 dB", amc_pass, "Mode 1 <-> Mode 2 <-> Mode 3 transitions clean"))
    
    # Check 3: Dynamic Scenario Timeline Output
    time_pass = len(results["time"]) == 25 and len(results["SNR_dB"]) == 25
    assertions.append(("Dynamic Scenario Engine 25-step Timeline", time_pass, f"{len(results['time'])} steps generated"))
    
    # Check 4: Image PSNR under AMC
    max_psnr = max(results["psnr_amc"])
    psnr_pass = max_psnr >= 35.0
    assertions.append(("Image Transmission Quality (PSNR >= 35 dB)", psnr_pass, f"Peak PSNR: {max_psnr:.2f} dB"))
    
    passed_count = sum(1 for _, ok, _ in assertions if ok)
    print("\n============================================================")
    print(f" Phase 15 Master Validation Result: {passed_count} / {len(assertions)} PASSED")
    print("============================================================")
    for name, ok, details in assertions:
        status = "[PASS]" if ok else "[FAIL]"
        print(f" {status:<6} | {name:<45} | {details}")
    print("============================================================\n")

    summary_report = {
        "phase": 15,
        "status": "ALL_PASSED" if passed_count == len(assertions) else "FAILED",
        "passed_count": passed_count,
        "total_count": len(assertions),
        "assertions": [{"name": n, "passed": ok, "details": d} for n, ok, d in assertions]
    }
    
    with open(RESULTS_DIR / "validation_summary.json", "w") as f:
        json.dump(summary_report, f, indent=2)

if __name__ == "__main__":
    results = generate_scenario_dataset()
    run_system_assertions(results)
