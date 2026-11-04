% satellite_link_budget.m
% SatLink-DT — Phase 7: Satellite Link Budget Calculator
%
% Computes the overall link budget including Effective Isotropic Radiated 
% Power (EIRP), received signal power, thermal noise floor, and resulting SNR.
%
% Physics:
%   EIRP_dBW  = P_tx_dBW + G_tx_dBi
%   P_rx_dBW  = EIRP_dBW - FSPL_dB + G_rx_dBi
%   P_N_W     = k_B * T_sys * Bandwidth
%   SNR_dB    = P_rx_dBW - P_N_dBW
%
% Usage:
%   [Prx_dBW, SNR_dB, fspl_dB] = satellite_link_budget(distance_m, bandwidth_Hz, p)
%
% Inputs:
%   distance_m   — Distance between satellite and ground station (meters)
%   bandwidth_Hz — Channel bandwidth (or symbol rate) in Hz
%   p            — Configuration struct from system_params()
%
% Outputs:
%   Prx_dBW      — Received signal power in dBW
%   SNR_dB       — Signal-to-Noise Ratio in dB
%   fspl_dB      — Free-Space Path Loss in dB

function [Prx_dBW, SNR_dB, fspl_dB] = satellite_link_budget(distance_m, bandwidth_Hz, p)
    % 1. Free Space Path Loss
    fspl_dB = free_space_path_loss(distance_m, p.freq_Hz, p.c_mps);
    
    % 2. EIRP (Effective Isotropic Radiated Power)
    Ptx_dBW = 10 * log10(p.tx_power_W);
    EIRP_dBW = Ptx_dBW + p.tx_gain_dBi;
    
    % 3. Received Power (Ideal FSPL only, no atmospheric/rain attenuation yet)
    Prx_dBW = EIRP_dBW - fspl_dB + p.rx_gain_dBi;
    
    % 4. Thermal Noise Power
    k_B = 1.380649e-23; % Boltzmann constant (Joules/Kelvin)
    noise_power_W = k_B * p.T_sys_K * bandwidth_Hz;
    noise_power_dBW = 10 * log10(noise_power_W);
    
    % 5. Signal-to-Noise Ratio (SNR)
    SNR_dB = Prx_dBW - noise_power_dBW;
end
