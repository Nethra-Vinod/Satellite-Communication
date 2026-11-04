% test_dynamic_channel.m
% SatLink-DT — Phase 9 Unit Test: Complete Dynamic Channel
%
% Tests the fully integrated physical channel. 
% Sweeps varying dynamic conditions (Distance, Rain Rate) and evaluates 
% end-to-end receiver performance (SNR and BER) after DSP compensation.
clc; clear; close all;
addpath(genpath(fileparts(fileparts(mfilename('fullpath')))));
p = system_params();

fprintf('=== Phase 9 Unit Test: Complete Dynamic Channel ===\n\n');

% ── Tuning Parameters for Visualization ────────────────────────
% We override some parameters strictly for this script to force the SNR
% into the "waterfall" region (0-15 dB) where BER is visible. Real satellite 
% links use high-gain antennas and strong FEC to operate in these regions.
p.tx_power_W = 0.5;   % Reduce transmit power to stress the link
fs_Hz        = 10e6;  % 10 MHz wideband signal (higher thermal noise floor)
numBits      = 100000; % Sufficient bits for smooth BER curves
bits         = generate_bits(numBits);
txSym        = bpsk_modulate(bits);

% ── Receiver DSP Pipeline (Helper) ─────────────────────────────
% Encapsulate the receiver DSP for reuse in both sweeps
process_rx = @(rx, m) bpsk_demodulate( ...
    mmse_equalizer( ...
        doppler_compensator(rx, m.fd_Hz, fs_Hz), ... % 1. Compensate Doppler
        m.h, ...                                     % 2. MMSE Eq (requires CSI h)
        mean(abs(txSym).^2) / 10^(m.SNR_dB/10) ...   %    Noise variance derived from SNR
    ) ...
);

% =========================================================================
% Sweep 1: Distance Sweep (Clear Sky)
% Evaluates FSPL degradation from LEO (500 km) toward MEO (15,000 km)
% =========================================================================
fprintf('Running Sweep 1: Satellite Distance (Clear Sky)...\n');
dists_km  = linspace(500, 15000, 20);
dists_m   = dists_km * 1000;
ber_dist  = zeros(size(dists_km));
snr_dist  = zeros(size(dists_km));

for i = 1:length(dists_m)
    % Conditions: Rain=0, Velocity=7500 m/s, Path=5km, K=10dB
    [rx, m] = dynamic_satellite_channel(txSym, fs_Hz, dists_m(i), ...
                                        0, 7500, 5, 10, p);
    rxBits = process_rx(rx, m);
    ber_dist(i) = calculate_ber(bits, rxBits);
    snr_dist(i) = m.SNR_dB;
end

% =========================================================================
% Sweep 2: Rain Rate Sweep (Fixed Distance: 5000 km)
% Evaluates atmospheric attenuation as weather worsens
% =========================================================================
fprintf('Running Sweep 2: Rain Rate (Fixed Distance = 5000 km)...\n');
rain_rates = linspace(0, 50, 20);
ber_rain   = zeros(size(rain_rates));
snr_rain   = zeros(size(rain_rates));

for i = 1:length(rain_rates)
    % Conditions: Dist=5000km, varying Rain, Velocity=7500 m/s, Path=5km, K=10dB
    [rx, m] = dynamic_satellite_channel(txSym, fs_Hz, 5000e3, ...
                                        rain_rates(i), 7500, 5, 10, p);
    rxBits = process_rx(rx, m);
    ber_rain(i) = calculate_ber(bits, rxBits);
    snr_rain(i) = m.SNR_dB;
end

% ── Visualization ──────────────────────────────────────────────
figure('Name', 'Complete Dynamic Satellite Channel', 'Position', [100, 100, 1200, 500]);

% Plot 1: SNR vs Distance
subplot(2,2,1);
plot(dists_km, snr_dist, 'b-', 'LineWidth', 2);
grid on;
xlabel('Distance (km)'); ylabel('SNR (dB)');
title('SNR Degradation via Path Loss');

% Plot 2: BER vs Distance
subplot(2,2,3);
semilogy(dists_km, ber_dist, 'ro-', 'LineWidth', 1.5);
grid on;
xlabel('Distance (km)'); ylabel('Bit Error Rate (BER)');
title('BER vs Satellite Distance');
ylim([1e-5, 1]);

% Plot 3: SNR vs Rain Rate
subplot(2,2,2);
plot(rain_rates, snr_rain, 'b-', 'LineWidth', 2);
grid on;
xlabel('Rain Rate (mm/hr)'); ylabel('SNR (dB)');
title('SNR Degradation via Atmospheric Rain');

% Plot 4: BER vs Rain Rate
subplot(2,2,4);
semilogy(rain_rates, ber_rain, 'ro-', 'LineWidth', 1.5);
grid on;
xlabel('Rain Rate (mm/hr)'); ylabel('Bit Error Rate (BER)');
title('BER vs Rain Severity (at 5000 km)');
ylim([1e-5, 1]);

fprintf('=== Visualization Generated ===\n');
