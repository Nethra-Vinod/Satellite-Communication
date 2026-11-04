% test_amc_satellite.m
% SatLink-DT — Phase 12 Validation: Adaptive Modulation and Coding (AMC)
%
% PURPOSE:
%   Validates the AMC controller under dynamic satellite channel conditions.
%   Demonstrates that the AMC dynamically switches modes to maintain a
%   target BER while maximizing throughput.
%
% SCENARIO:
%   Sweep satellite distance from 500 km (LEO) to 25000 km (MEO/GEO orbit),
%   which naturally varies the channel SNR due to Free Space Path Loss (FSPL).
%
% SCHEMES COMPARED:
%   1. Fixed Robust (Mode 1): BPSK + FEC (always 0.5 bits/symbol)
%   2. Fixed Fast   (Mode 3): QPSK Uncoded (always 2.0 bits/symbol)
%   3. Adaptive AMC (Modes 1, 2, 3): Dynamically selected based on SNR
%
% METRICS RECORDED:
%   BER, FER, Throughput (bits/symbol)

clc; clear; close all;
addpath(genpath(fileparts(fileparts(mfilename('fullpath')))));
p = system_params();

fprintf('=== Phase 12: Adaptive Modulation and Coding (AMC) Validation ===\n\n');

% ── Simulation Parameters ─────────────────────────────────────────────────
rng(42);
p.tx_power_W = 0.5;         % Stress the link
fs_Hz        = 10e6;        % 10 MHz symbol rate
num_info_bits = 50000;      % Information bits per trial
frame_size   = 1504;        % MPEG-2 TS frame size

rain_rate_mmhr = 5;         % Fixed moderate rain
v_rel_mps      = 7500;      % LEO velocity
eff_path_km    = 5;         % Rain cell depth
K_dB           = 10;        % Rician K-factor

% Sweep Distance (km)
dists_km = linspace(500, 25000, 20);
dists_m  = dists_km * 1000;

% Arrays for results
ber_fixed1  = zeros(size(dists_km));
fer_fixed1  = zeros(size(dists_km));
thru_fixed1 = 0.5 * ones(size(dists_km));

ber_fixed3  = zeros(size(dists_km));
fer_fixed3  = zeros(size(dists_km));
thru_fixed3 = 2.0 * ones(size(dists_km));

ber_amc     = zeros(size(dists_km));
fer_amc     = zeros(size(dists_km));
thru_amc    = zeros(size(dists_km));
mode_amc    = zeros(size(dists_km));

snr_actual  = zeros(size(dists_km));

% Information bits (same for all tests)
info_bits = generate_bits(num_info_bits);

fprintf('Sweeping distance from %.0f km to %.0f km...\n', dists_km(1), dists_km(end));
fprintf('%-10s  %-8s  %-14s  %-14s  %-14s\n', 'Dist (km)', 'SNR (dB)', 'AMC Mode', 'AMC BER', 'AMC Thru (bps)');
fprintf('%s\n', repmat('-', 1, 70));

for i = 1:length(dists_m)
    dist = dists_m(i);
    
    % ── 1. Estimate Expected SNR ──────────────────────────────────────────
    % In a real system, SNR is estimated from pilots. Here we calculate the
    % expected link budget SNR to make our AMC decision before transmitting.
    [~, SNR_clear_dB, ~] = satellite_link_budget(dist, fs_Hz, p);
    atten_dB = rain_attenuation(rain_rate_mmhr, p.freq_Hz, eff_path_km);
    expected_snr_dB = SNR_clear_dB - atten_dB;
    
    % Get AMC decision
    amc_state = amc_controller(expected_snr_dB);
    mode_amc(i) = amc_state.mode_idx;
    thru_amc(i) = amc_state.efficiency;
    
    % ── Helper to execute a specific mode ────────────────────────────────
    % We define a local function/block to run the transmitter and receiver
    % for a given mode configuration.
    
    run_mode = @(mod_type, use_fec) simulate_link(info_bits, mod_type, use_fec, ...
        dist, rain_rate_mmhr, v_rel_mps, eff_path_km, K_dB, fs_Hz, p);
        
    % ── 2. Run Fixed Mode 1 (BPSK + FEC) ──────────────────────────────────
    % Always reset RNG before channel so all schemes experience identical fading/noise
    rng(42 + i); 
    [rx_bits_m1, snr_m1] = run_mode('BPSK', true);
    ber_fixed1(i) = calculate_ber(info_bits, rx_bits_m1);
    fer_fixed1(i) = calculate_fer(info_bits, rx_bits_m1, frame_size);
    snr_actual(i) = snr_m1; % Store true channel SNR
    
    % ── 3. Run Fixed Mode 3 (QPSK + No FEC) ───────────────────────────────
    rng(42 + i);
    [rx_bits_m3, ~] = run_mode('QPSK', false);
    ber_fixed3(i) = calculate_ber(info_bits, rx_bits_m3);
    fer_fixed3(i) = calculate_fer(info_bits, rx_bits_m3, frame_size);
    
    % ── 4. Run AMC Mode ───────────────────────────────────────────────────
    rng(42 + i);
    [rx_bits_amc, ~] = run_mode(amc_state.modulation, amc_state.fec);
    ber_amc(i) = calculate_ber(info_bits, rx_bits_amc);
    fer_amc(i) = calculate_fer(info_bits, rx_bits_amc, frame_size);
    
    fprintf('%-10.0f  %-8.2f  Mode %d %-8s  %-14.2e  %-14.1f\n', ...
            dists_km(i), snr_actual(i), amc_state.mode_idx, ['(' amc_state.modulation ')'], ...
            ber_amc(i), thru_amc(i));
end

% ── Visualization ─────────────────────────────────────────────────────────
fig = figure('Name', 'Phase 12: Adaptive Modulation and Coding Performance', ...
             'Position', [50, 50, 1400, 450]);

% Plot 1: Channel SNR and AMC Mode Selection vs Distance
subplot(1,3,1);
yyaxis left;
plot(dists_km, snr_actual, 'b-', 'LineWidth', 2);
ylabel('Channel SNR (dB)');
yline(11.0, 'k--', 'Mode 3 Threshold');
yline(5.0, 'k:', 'Mode 2 Threshold');
ylim([-5, 20]);

yyaxis right;
stairs(dists_km, mode_amc, 'r-', 'LineWidth', 2);
ylabel('Selected AMC Mode');
ylim([0.5, 3.5]);
yticks([1 2 3]);
yticklabels({'1 (BPSK+FEC)', '2 (QPSK+FEC)', '3 (QPSK)'});
set(gca, 'YColor', 'r');

xlabel('Satellite Distance (km)');
title('Dynamic Channel & AMC Selection');
grid on;

% Plot 2: BER vs Distance
subplot(1,3,2);
semilogy(dists_km, ber_fixed3, 'rs-', 'LineWidth', 1.5, 'DisplayName', 'Fixed QPSK (No FEC)');
hold on;
semilogy(dists_km, ber_amc, 'go-', 'LineWidth', 2, 'DisplayName', 'Adaptive AMC');
semilogy(dists_km, ber_fixed1, 'b^-', 'LineWidth', 1.5, 'DisplayName', 'Fixed BPSK + FEC');
yline(1e-4, 'k--', 'Target BER = 1e-4', 'HandleVisibility', 'off');

xlabel('Satellite Distance (km)');
ylabel('Bit Error Rate (BER)');
title('Reliability (BER)');
legend('Location', 'northwest');
ylim([1e-5, 1]);
grid on;

% Plot 3: Throughput vs Distance
subplot(1,3,3);
plot(dists_km, thru_fixed3, 'rs-', 'LineWidth', 1.5, 'DisplayName', 'Fixed QPSK (No FEC)');
hold on;
plot(dists_km, thru_amc, 'go-', 'LineWidth', 2, 'DisplayName', 'Adaptive AMC');
plot(dists_km, thru_fixed1, 'b^-', 'LineWidth', 1.5, 'DisplayName', 'Fixed BPSK + FEC');

xlabel('Satellite Distance (km)');
ylabel('Throughput (bits/symbol)');
title('Spectral Efficiency');
legend('Location', 'northeast');
ylim([0, 2.5]);
grid on;

sgtitle('Phase 12: Rule-Based Adaptive Modulation and Coding (AMC)', 'FontWeight', 'bold');

fprintf('\n=== Phase 12 AMC Validation Complete ===\n');


% =========================================================================
% Local Simulation Helper
% =========================================================================
function [rx_info_bits, snr_actual] = simulate_link(info_bits, mod_type, use_fec, ...
    dist, rain, v, path, K, fs, p)

    num_info = length(info_bits);
    
    % 1. Transmitter
    if use_fec
        [tx_bits, ~] = conv_encode(info_bits);
    else
        tx_bits = info_bits;
    end
    
    if strcmp(mod_type, 'BPSK')
        tx_sym = bpsk_modulate(tx_bits);
    elseif strcmp(mod_type, 'QPSK')
        tx_sym = qpsk_modulate(tx_bits);
    else
        error('Unknown modulation');
    end
    
    % 2. Channel
    [rx_sym, m] = dynamic_satellite_channel(tx_sym, fs, dist, rain, v, path, K, p);
    snr_actual = m.SNR_dB;
    
    % 3. Receiver DSP
    noise_var = mean(abs(tx_sym).^2) / 10^(snr_actual/10);
    rx_eq = mmse_equalizer(doppler_compensator(rx_sym, m.fd_Hz, fs), m.h, noise_var);
    
    % 4. Demodulation and Decoding
    if use_fec
        if strcmp(mod_type, 'BPSK')
            [llr, ~] = bpsk_demodulate_soft(rx_eq, noise_var);
        else
            [llr, ~] = qpsk_demodulate_soft(rx_eq, noise_var);
        end
        rx_info_bits = viterbi_decode(llr, num_info, 'soft');
    else
        if strcmp(mod_type, 'BPSK')
            rx_info_bits = bpsk_demodulate(rx_eq);
        else
            rx_info_bits = qpsk_demodulate(rx_eq);
        end
    end
end
