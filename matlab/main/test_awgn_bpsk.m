% test_awgn_bpsk.m
% SatLink-DT — Phase 3 Unit Test: Single-point BPSK over AWGN.
% Produces transmitted and received symbol plots for visual inspection.
clc; clear; close all;
addpath(genpath(fileparts(fileparts(mfilename('fullpath')))));
p = system_params();
rng(p.rng_seed);

snr_dB  = 10;
numBits = p.num_bits;

bits      = generate_bits(numBits);
txSymbols = bpsk_modulate(bits);
rxSymbols = awgn_channel(txSymbols, snr_dB);
rxBits    = bpsk_demodulate(rxSymbols);
ber       = calculate_ber(bits, rxBits);

fprintf('SNR     = %.2f dB\n', snr_dB);
fprintf('BER     = %.6f\n', ber);
fprintf('Theory  = %.6f\n', 0.5 * erfc(sqrt(10^(snr_dB/10))));

% ── Transmitted symbols (first 100) ──────────────────────────
figure('Name', 'BPSK TX Symbols');
plot(txSymbols(1:100), 'bo-', 'MarkerSize', 4);
grid on;
xlabel('Symbol Index'); ylabel('Amplitude');
title('Transmitted BPSK Symbols (First 100)');
ylim([-2 2]);

% ── Received symbols after AWGN ──────────────────────────────
figure('Name', 'BPSK RX Symbols After AWGN');
plot(rxSymbols(1:100), 'ro-', 'MarkerSize', 4);
hold on;
yline(0, 'k--', 'Decision boundary');
grid on;
xlabel('Symbol Index'); ylabel('Amplitude');
title(sprintf('Received BPSK Symbols After AWGN (SNR = %d dB)', snr_dB));
ylim([-3 3]);