// SatLink-DT — Browser Physics Engine
// Matches MATLAB physical models (Friis FSPL, ITU-R P.838 Rain, AMC Controller, Link Budget)

export function systemParams() {
  return {
    freq_Hz: 12e9,       // 12 GHz (Ku-band)
    tx_power_W: 0.5,     // 0.5 W (stressed link)
    tx_gain_dBi: 40,     // 40 dBi
    rx_gain_dBi: 35,     // 35 dBi
    T_sys_K: 150,        // 150 K
    c_mps: 3e8,          // Speed of light
    fs_Hz: 10e6,         // 10 MHz symbol rate
    k_B: 1.38e-23,       // Boltzmann constant
    K_dB_default: 10     // SatLink-DT standard Rician K-factor
  };
}

export function freeSpacePathLoss(distance_m, freq_Hz = 12e9) {
  const c = 3e8;
  const lambda = c / freq_Hz;
  const fspl = (4 * Math.PI * distance_m) / lambda;
  return 20 * Math.log10(fspl);
}

export function rainAttenuation(rain_rate_mmhr, freq_Hz = 12e9, eff_path_km = 5) {
  if (rain_rate_mmhr <= 0) return 0;
  // ITU-R P.838 coefficients for Ku-band (~12 GHz)
  const k = 0.0188;
  const alpha = 1.217;
  const gamma_R = k * Math.pow(rain_rate_mmhr, alpha); // dB/km
  return gamma_R * eff_path_km; // dB
}

export function satelliteLinkBudget(distance_m, fs_Hz = 10e6, p = systemParams()) {
  const P_tx_dBW = 10 * Math.log10(p.tx_power_W);
  const fspl_dB = freeSpacePathLoss(distance_m, p.freq_Hz);
  const P_rx_dBW = P_tx_dBW + p.tx_gain_dBi + p.rx_gain_dBi - fspl_dB;
  
  const N_0_dBW_Hz = 10 * Math.log10(p.k_B * p.T_sys_K);
  const N_total_dBW = N_0_dBW_Hz + 10 * Math.log10(fs_Hz);
  const SNR_clear_dB = P_rx_dBW - N_total_dBW;
  
  return { P_rx_dBW, SNR_clear_dB, fspl_dB, N_total_dBW };
}

export function evaluateAmcController(snr_estimate_dB) {
  const THRESH_QPSK_FEC = 5.0;
  const THRESH_QPSK_UNC = 11.0;
  
  if (snr_estimate_dB < THRESH_QPSK_FEC) {
    return {
      mode_idx: 1,
      modulation: 'BPSK',
      fec: true,
      fec_rate: 0.5,
      efficiency: 0.5, // bits/symbol
      name: 'BPSK + FEC (Rate 1/2)',
      color: '#f43f5e'
    };
  } else if (snr_estimate_dB < THRESH_QPSK_UNC) {
    return {
      mode_idx: 2,
      modulation: 'QPSK',
      fec: true,
      fec_rate: 0.5,
      efficiency: 1.0, // bits/symbol
      name: 'QPSK + FEC (1/2)',
      color: '#f59e0b'
    };
  } else {
    return {
      mode_idx: 3,
      modulation: 'QPSK',
      fec: false,
      fec_rate: 1.0,
      efficiency: 2.0, // bits/symbol
      name: 'QPSK uncoded',
      color: '#10b981'
    };
  }
}

// Calculate theoretical BER for BPSK/QPSK in AWGN / Rician
export function calculateTheoreticalBer(snr_dB, amcState) {
  const snr_linear = Math.pow(10, snr_dB / 10);
  
  // Q-function approximation erfc(x / sqrt(2)) / 2
  const erfc = (x) => {
    // Abramowitz and Stegun approximation
    const t = 1.0 / (1.0 + 0.5 * Math.abs(x));
    const tau = t * Math.exp(-x * x - 1.26551223 +
      t * (1.00002368 +
      t * (0.37409196 +
      t * (0.09678418 +
      t * (-0.18628806 +
      t * (0.27886807 +
      t * (-1.13520398 +
      t * (1.48851587 +
      t * (-0.82215223 +
      t * 0.17087277)))))))))
    return x >= 0 ? tau : 2.0 - tau;
  };
  
  const Q = (x) => 0.5 * erfc(x / Math.SQRT2);
  
  let ber_uncoded = Q(Math.sqrt(2 * snr_linear));
  if (snr_dB < -2) ber_uncoded = 0.5;
  
  if (amcState.fec) {
    // Viterbi Rate 1/2 Soft Decoding bound: P_b <= ~0.5 * (2 * sqrt(p*(1-p)))^7
    const p = ber_uncoded;
    const ber_coded = Math.min(p, 0.5 * Math.pow(2 * Math.sqrt(p * (1 - p)), 7));
    return Math.max(1e-6, ber_coded);
  }
  
  return Math.max(1e-6, ber_uncoded);
}

export function computeChannelStep(distance_km, rain_mmhr, v_rel_mps, p = systemParams()) {
  const dist_m = distance_km * 1000;
  const lb = satelliteLinkBudget(dist_m, p.fs_Hz, p);
  const atten_dB = rainAttenuation(rain_mmhr, p.freq_Hz, 5);
  const actual_SNR_dB = lb.SNR_clear_dB - atten_dB;
  const fd_Hz = (v_rel_mps / p.c_mps) * p.freq_Hz;
  
  const amcState = evaluateAmcController(actual_SNR_dB);
  const ber_amc = calculateTheoreticalBer(actual_SNR_dB, amcState);
  
  const state_fixed1 = evaluateAmcController(-10); // Force Mode 1
  const state_fixed3 = evaluateAmcController(20);  // Force Mode 3
  
  const ber_fixed1 = calculateTheoreticalBer(actual_SNR_dB, { fec: true });
  const ber_fixed3 = calculateTheoreticalBer(actual_SNR_dB, { fec: false });
  
  const thru_amc_Mbps = (amcState.efficiency * p.fs_Hz) / 1e6;
  const thru_fixed1_Mbps = (0.5 * p.fs_Hz) / 1e6;
  const thru_fixed3_Mbps = (2.0 * p.fs_Hz) / 1e6;
  
  // Image PSNR estimate
  const psnr_amc = Math.min(50, Math.max(8, -10 * Math.log10(Math.max(1e-6, ber_amc * 4))));
  const ssim_amc = Math.min(1.0, Math.max(0.1, 1.0 - ber_amc * 8));

  return {
    dist_km: distance_km,
    rain_mmhr,
    v_rel_mps,
    fspl_dB: lb.fspl_dB,
    atten_dB,
    Prx_dBW: lb.P_rx_dBW - atten_dB,
    actual_SNR_dB,
    fd_Hz,
    rician_k_factor_dB: p.K_dB_default,
    amcState,
    ber_amc,
    fer_amc: Math.min(1.0, ber_amc * 15),
    thru_amc_Mbps,
    ber_fixed1,
    ber_fixed3,
    thru_fixed1_Mbps,
    thru_fixed3_Mbps,
    psnr_amc,
    ssim_amc
  };
}

export function computeOrbitalGeometry(trueAnomaly_deg, altitude_km, gsLat_deg = 35.6) {
  const R_E = 6371;
  const r_sat = R_E + altitude_km;
  const theta = trueAnomaly_deg * Math.PI / 180;
  const x_sat = r_sat * Math.cos(theta);
  const y_sat = r_sat * Math.sin(theta);
  const dist_km = Math.sqrt((x_sat - R_E)**2 + y_sat**2);
  const GM = 398600.4418;
  const v_orb_kms = Math.sqrt(GM / r_sat);
  const omega = v_orb_kms / r_sat;
  const v_radial_kms = (r_sat * R_E * Math.sin(theta) * omega) / dist_km;
  const v_rel_mps = v_radial_kms * 1000;
  let sinEl = (r_sat**2 - dist_km**2 - R_E**2) / (2 * dist_km * R_E);
  sinEl = Math.max(-1, Math.min(1, sinEl));
  const elevation_deg = Math.asin(sinEl) * 180 / Math.PI;
  return { dist_km, v_rel_mps, elevation_deg, v_orb_kms };
}

