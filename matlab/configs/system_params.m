% system_params.m
% SatLink-DT — Centralized simulation parameters
% All scripts must load this file instead of hardcoding values.
% Usage: p = system_params();

function p = system_params()
    % ── Simulation ─────────────────────────────────────────────
    p.rng_seed   = 42;          % Global random seed
    p.num_bits   = 100000;      % Default bit count per trial

    % ── SNR sweep ──────────────────────────────────────────────
    p.snr_min    = 0;           % dB
    p.snr_max    = 14;          % dB  (was 8 in old scripts — extended)
    p.snr_step   = 1;           % dB
    p.snr_values = p.snr_min : p.snr_step : p.snr_max;

    % ── Rician channel ─────────────────────────────────────────
    p.K_dB_default = 10;        % K-factor (dB) for standard runs
    p.K_sweep      = [0 2 5 10 15 20];  % K values for sensitivity study

    % ── Modulation ─────────────────────────────────────────────
    p.mod_order_bpsk = 2;
    p.mod_order_qpsk = 4;
    p.bits_per_symbol_bpsk = 1;
    p.bits_per_symbol_qpsk = 2;

    % ── Link budget (Phase 7 — placeholders until implemented) ─
    p.freq_Hz     = 12e9;       % Carrier frequency (Ku-band), Hz
    p.tx_power_W  = 10;         % Transmit power, Watts
    p.tx_gain_dBi = 40;         % Transmit antenna gain, dBi
    p.rx_gain_dBi = 35;         % Receive antenna gain, dBi
    p.T_sys_K     = 150;        % System noise temperature, Kelvin

    % ── Doppler (Phase 6 — placeholders) ───────────────────────
    p.c_mps       = 3e8;        % Speed of light, m/s
    p.leo_alt_km  = 550;        % LEO altitude, km
    p.geo_alt_km  = 35786;      % GEO altitude, km

    % ── Rain (Phase 8 — placeholders) ──────────────────────────
    p.rain_rate_mmhr = 5;       % Rain rate, mm/hr (moderate)

    % ── Results path ───────────────────────────────────────────
    p.results_dir = fullfile(fileparts(mfilename('fullpath')), ...
                             '..', 'results');
end
