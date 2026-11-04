% test_doppler.m
% SatLink-DT — Phase 6 Unit Test: Doppler Modeling & Compensation
%
% Visualizes the effect of satellite Doppler shift on a BPSK/QPSK signal.
clc; clear; close all;
addpath(genpath(fileparts(fileparts(mfilename('fullpath')))));
p = system_params();
rng(p.rng_seed);

fprintf('=== Phase 6 Unit Test: Doppler Modeling ===\n\n');

% ── Physics-based parameters ───────────────────────────────────
fs_Hz = 1e6; % 1 Msps symbol rate
fc_Hz = p.freq_Hz; % 12 GHz (Ku-band)
v_leo = sqrt(3.986e14 / ((6371 + p.leo_alt_km) * 1000)); % LEO orbital velocity (~7.58 km/s)
v_rel = v_leo * 0.5; % Assume 50% max relative velocity for this snapshot

% Calculate actual physics-based Doppler shift
fd_max = (v_leo / p.c_mps) * fc_Hz;
fd_Hz  = (v_rel / p.c_mps) * fc_Hz;

fprintf('Satellite Alt: %d km\n', p.leo_alt_km);
fprintf('Carrier Freq : %.1f GHz\n', fc_Hz / 1e9);
fprintf('Max Velocity : %.2f km/s\n', v_leo / 1000);
fprintf('Max Doppler  : %.1f kHz\n', fd_max / 1e3);
fprintf('Test Doppler : %.1f kHz\n\n', fd_Hz / 1e3);

% ── Generate Signal ────────────────────────────────────────────
numBits = 2000;
bits = generate_bits(numBits);
txSym = qpsk_modulate(bits); % QPSK shows phase rotation clearly

% ── Apply Doppler Channel ──────────────────────────────────────
rxSym_clean, t = doppler_channel(txSym, fd_Hz, fs_Hz);
rxSym = awgn_channel(rxSym_clean, 20); % Add light AWGN (20 dB) for realism

% ── Apply Compensation ─────────────────────────────────────────
% Test with perfect CSI first
compSym_perfect = doppler_compensator(rxSym, fd_Hz, fs_Hz);

% Test with small estimation error (e.g., 500 Hz error)
fd_error = 500;
compSym_error = doppler_compensator(rxSym, fd_Hz - fd_error, fs_Hz);

% ── Validate Bit Recovery ──────────────────────────────────────
% Without compensation (should be ~0.5 BER due to spinning phase)
rxBits_uncomp = qpsk_demodulate(rxSym);
ber_uncomp = calculate_ber(bits, rxBits_uncomp);

% With perfect compensation
rxBits_perfect = qpsk_demodulate(compSym_perfect);
ber_perfect = calculate_ber(bits, rxBits_perfect);

fprintf('BER (Uncompensated)    : %.4f (Expected ~0.5)\n', ber_uncomp);
fprintf('BER (Perfect Comp)     : %.6f (Expected 0.0)\n', ber_perfect);
fprintf('Unit Test %s\n\n', evalc('if ber_perfect==0, disp(''PASS''); else, disp(''FAIL''); end'));

% ── Visualization ──────────────────────────────────────────────
figure('Name', 'Doppler Effect on QPSK', 'Position', [100, 100, 1200, 400]);

subplot(1,3,1);
scatter(real(txSym), imag(txSym), 15, 'bo', 'filled');
grid on; axis equal; xlim([-1.5 1.5]); ylim([-1.5 1.5]);
title('1. Transmitted QPSK');
xlabel('I'); ylabel('Q');

subplot(1,3,2);
% Color-code by time to show the spinning
scatter(real(rxSym), imag(rxSym), 10, t, 'filled');
colormap('jet');
grid on; axis equal; xlim([-1.5 1.5]); ylim([-1.5 1.5]);
title(sprintf('2. Doppler Shifted (%.1f kHz)', fd_Hz/1e3));
xlabel('I'); ylabel('Q');

subplot(1,3,3);
scatter(real(compSym_perfect), imag(compSym_perfect), 15, 'ro', 'filled');
grid on; axis equal; xlim([-1.5 1.5]); ylim([-1.5 1.5]);
title('3. Doppler Compensated');
xlabel('I'); ylabel('Q');

fprintf('=== Visualization Generated ===\n');
