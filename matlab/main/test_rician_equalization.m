clc;
clear;
close all;
rng(42);
% Test data
bits = [0; 1; 0; 1; 1];
% BPSK modulation
txSymbols = bpsk_modulate(bits);
% Rician channel
K_dB = 10;
[fadedSymbols, h] = rician_channel_with_h(txSymbols, K_dB);
% Equalization
equalizedSymbols = rician_equalizer(fadedSymbols, h);
% Display
disp('Transmitted symbols:');
disp(txSymbols);
disp('Faded symbols:');
disp(fadedSymbols);
disp('Equalized symbols:');
disp(equalizedSymbols);