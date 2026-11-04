% dynamic_satellite_channel.m
% SatLink-DT — Phase 9: Complete Dynamic Satellite Channel Integration
%
% Integrates all previously validated physical models into a single, cohesive 
% dynamic channel pipeline. 
%
% Signal flow:
%   1. Link Budget (Phase 7) & Rain Attenuation (Phase 8) -> Derives SNR
%   2. Rician Fading (Phase 4) -> Multi-path / LOS fading
%   3. Doppler Shift (Phase 6) -> Carrier frequency offset from velocity
%   4. AWGN (Phase 3) -> Applies thermal noise based on derived SNR
%
% Usage:
%   [rx_signal, metrics] = dynamic_satellite_channel(tx_signal, fs_Hz, ...
%            distance_m, rain_rate_mmhr, v_rel_mps, eff_path_km, K_dB, p)
%
% Inputs:
%   tx_signal      — Transmitted baseband symbols
%   fs_Hz          — Symbol/Sample rate in Hz
%   distance_m     — Propagation distance in meters
%   rain_rate_mmhr — Rain rate in mm/h
%   v_rel_mps      — Relative velocity between satellite and ground in m/s
%   eff_path_km    — Effective path length through the rain cell in km
%   K_dB           — Rician K-factor in dB
%   p              — System parameters struct (from system_params())
%
% Outputs:
%   rx_signal      — The final received, degraded baseband signal
%   metrics        — Struct containing channel state information (CSI) 
%                    and link budget metrics (SNR, Attenuation, h, fd_Hz)

function [rx_signal, metrics] = dynamic_satellite_channel(tx_signal, fs_Hz, ...
                  distance_m, rain_rate_mmhr, v_rel_mps, eff_path_km, K_dB, p)

    % ── 1. Path Loss & Link Budget ─────────────────────────────────
    % Get clear-sky received power and ideal SNR
    [Prx_clear_dBW, SNR_clear_dB, fspl_dB] = satellite_link_budget(distance_m, fs_Hz, p);
    
    % ── 2. Rain Attenuation ────────────────────────────────────────
    % Calculate specific and total rain attenuation
    atten_dB = rain_attenuation(rain_rate_mmhr, p.freq_Hz, eff_path_km);
    
    % ── 3. Final Resulting SNR ─────────────────────────────────────
    SNR_actual_dB = SNR_clear_dB - atten_dB;
    Prx_actual_dBW = Prx_clear_dBW - atten_dB;
    
    % ── 4. Rician Fading (Multi-path & LOS) ────────────────────────
    % Apply fading, extracting the channel coefficient 'h'
    [faded_signal, h] = rician_channel(tx_signal, K_dB);
    
    % ── 5. Doppler Shift ───────────────────────────────────────────
    % Calculate physical Doppler shift and apply phase rotation
    fd_Hz = (v_rel_mps / p.c_mps) * p.freq_Hz;
    [doppler_signal, ~] = doppler_channel(faded_signal, fd_Hz, fs_Hz);
    
    % ── 6. Additive White Gaussian Noise ───────────────────────────
    % Apply thermal noise based on the strictly derived SNR
    rx_signal = awgn_channel(doppler_signal, SNR_actual_dB);
    
    % ── Assemble Metrics ───────────────────────────────────────────
    metrics.SNR_dB   = SNR_actual_dB;
    metrics.Prx_dBW  = Prx_actual_dBW;
    metrics.fspl_dB  = fspl_dB;
    metrics.atten_dB = atten_dB;
    metrics.h        = h;
    metrics.fd_Hz    = fd_Hz;

end
