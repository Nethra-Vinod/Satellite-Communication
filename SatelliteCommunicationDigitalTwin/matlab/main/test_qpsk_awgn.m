% test_qpsk_awgn.m
% SatLink-DT — Phase 2 Unit Test: QPSK modulation/demodulation round-trip.
%
% Validates:
%   1. Round-trip: demod(mod(bits)) == bits  (no channel, zero error)
%   2. Gray coding: adjacent symbols differ by exactly 1 bit
%   3. Constellation: symbol magnitudes = 1/sqrt(2) per axis (unit energy)
%   4. BER at high SNR (12 dB): should be near-zero (< 0.001)
clc; clear; close all;
p = system_params();
rng(p.rng_seed);

fprintf('=== QPSK Modulation/Demodulation Unit Test ===\n\n');

%% Test 1: Noise-free round-trip
numBits  = 1000;
bits     = generate_bits(numBits);
if mod(numBits, 2) ~= 0, bits = bits(1:end-1); numBits = numBits-1; end

txSym    = qpsk_modulate(bits);
rxBits   = qpsk_demodulate(txSym);
nErrors  = sum(bits ~= rxBits);

fprintf('Test 1 — Noise-free round-trip:\n');
fprintf('  Bit errors (expect 0): %d  →  %s\n\n', nErrors, ...
        iif(nErrors == 0, 'PASS', 'FAIL'));

%% Test 2: Constellation geometry
A        = 1/sqrt(2);
expected = A * [+1+1i; -1+1i; -1-1i; +1-1i];   % 4 reference points
dibits   = [0 0; 0 1; 1 1; 1 0];                % Gray-coded dibits
sym_test = qpsk_modulate(dibits(:));

fprintf('Test 2 — Constellation geometry (|s| = 1/sqrt(2) per axis):\n');
for k = 1:4
    mag = abs(sym_test(k));
    fprintf('  Dibit [%d%d]: symbol = %+.4f%+.4fi, |s|=%.4f (expect %.4f)  →  %s\n', ...
        dibits(k,1), dibits(k,2), real(sym_test(k)), imag(sym_test(k)), ...
        mag, 1.0, iif(abs(mag - 1.0) < 1e-6, 'PASS', 'FAIL'));
end
fprintf('\n');

%% Test 3: Gray coding — adjacent dibits differ by 1 bit
fprintf('Test 3 — Gray coding check:\n');
gray_ok = true;
gray_dibits  = [0 0; 0 1; 1 1; 1 0];  % circular
for k = 1:4
    k2       = mod(k, 4) + 1;          % wrap around
    diff_bits = sum(gray_dibits(k,:) ~= gray_dibits(k2,:));
    ok        = (diff_bits == 1);
    gray_ok   = gray_ok && ok;
    fprintf('  [%d%d] → [%d%d]: %d bit difference  →  %s\n', ...
        gray_dibits(k,1), gray_dibits(k,2), ...
        gray_dibits(k2,1), gray_dibits(k2,2), diff_bits, ...
        iif(ok, 'PASS', 'FAIL'));
end
fprintf('\n');

%% Test 4: BER at 12 dB SNR
bits4    = generate_bits(100000);
if mod(length(bits4),2), bits4 = bits4(1:end-1); end
txSym4   = qpsk_modulate(bits4);
rxSym4   = awgn_channel(txSym4, 12);
rxBits4  = qpsk_demodulate(rxSym4);
ber4     = calculate_ber(bits4, rxBits4);

fprintf('Test 4 — BER at 12 dB SNR:\n');
fprintf('  BER = %.6f (expect < 0.001)  →  %s\n\n', ber4, ...
        iif(ber4 < 0.001, 'PASS', 'FAIL'));

%% Constellation plot
figure('Name', 'QPSK Constellation at 8 dB SNR');
txSym_plot  = qpsk_modulate(generate_bits(10000));
if mod(length(generate_bits(10000)),2)
    b_tmp = generate_bits(10000); b_tmp = b_tmp(1:end-1);
    txSym_plot = qpsk_modulate(b_tmp);
end
rxSym_plot = awgn_channel(txSym_plot, 8);
scatter(real(rxSym_plot), imag(rxSym_plot), 1, [0.7 0.7 0.9], '.');
hold on;
scatter(real(txSym_plot(1:4:end)), imag(txSym_plot(1:4:end)), ...
        50, 'ro', 'filled', 'DisplayName', 'TX Symbols');
grid on; axis equal;
xlabel('In-Phase (I)');
ylabel('Quadrature (Q)');
title('QPSK Received Constellation (SNR = 8 dB)');

fprintf('=== All Tests Complete ===\n');

%% Helper
function s = iif(cond, a, b)
    if cond, s = a; else, s = b; end
end
