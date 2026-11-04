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
% Display
disp('Transmitted symbols:');
disp(txSymbols);
disp('Rician channel coefficients h:');
disp(h);
disp('Faded symbols:');
disp(fadedSymbols);
% Verify y = h*x
calculatedSymbols = h .* txSymbols;
difference = max(abs(fadedSymbols - calculatedSymbols));
fprintf('Maximum equation error = %.12f\n', difference);
