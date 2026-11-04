clc;
clear;
close all;
rng(42);
% Parameters
numBits = 100000;
snr_dB = 10;
K_dB = 10;
% Generate bits
bits = generate_bits(numBits);
% BPSK modulation
txSymbols = bpsk_modulate(bits);
% Rician fading
fadedSymbols = rician_channel(txSymbols, K_dB);
% AWGN
rxSymbols = awgn_channel(fadedSymbols, snr_dB);
% BPSK demodulation
rxBits = bpsk_demodulate(rxSymbols);
% BER
ber = calculate_ber(bits, rxBits);
% Display
fprintf('SNR = %.2f dB\n', snr_dB);
fprintf('Rician K-factor = %.2f dB\n', K_dB);
fprintf('BER = %.6f\n', ber);