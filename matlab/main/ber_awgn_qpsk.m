% ber_awgn_qpsk.m
% SatLink-DT — Phase 3: BER vs SNR for QPSK over AWGN.
%
% QPSK shares the same Pb vs Eb/N0 curve as BPSK (each I/Q axis
% is independently a BPSK decision). Theoretical curve is identical:
%   Pe = Q(sqrt(2*Eb/N0)) = 0.5*erfc(sqrt(Eb/N0))
%
% For QPSK: Eb/N0 = SNR_per_sample - 10*log10(2)  (2 bits/symbol)
% This script plots BER vs Es/N0 (per-symbol SNR) for apples-to-apples
% comparison with ber_awgn_bpsk.m, which also uses per-sample SNR.
clc; clear; close all;
p = system_params();
rng(p.rng_seed);

numBits   = p.num_bits;
snrValues = p.snr_values;   % Es/N0 in dB (per complex symbol)
berSim    = zeros(size(snrValues));

% ── Simulation ─────────────────────────────────────────────────
for i = 1:length(snrValues)
    bits = generate_bits(numBits);

    % QPSK requires even number of bits
    if mod(length(bits), 2) ~= 0
        bits = bits(1:end-1);
    end

    txSymbols = qpsk_modulate(bits);
    rxSymbols = awgn_channel(txSymbols, snrValues(i));  % auto complex noise
    rxBits    = qpsk_demodulate(rxSymbols);
    berSim(i) = calculate_ber(bits, rxBits);
end

% ── Theoretical BER ────────────────────────────────────────────
% For QPSK, Pe per bit = Q(sqrt(2*Eb/N0))
% Since Es = 2*Eb → Eb/N0 (dB) = Es/N0 (dB) - 10*log10(2)
EbN0_dB   = snrValues - 10*log10(2);
berTheory  = 0.5 * erfc(sqrt(10.^(EbN0_dB / 10)));

% ── Display ────────────────────────────────────────────────────
T = table(snrValues', EbN0_dB', berSim', berTheory', ...
    'VariableNames', {'EsN0_dB', 'EbN0_dB', 'BER_Simulated', 'BER_Theoretical'});
disp(T);

% ── Plot ───────────────────────────────────────────────────────
figure('Name', 'QPSK over AWGN');
semilogy(EbN0_dB, berSim,    'bo-', 'LineWidth', 1.5, 'DisplayName', 'QPSK Simulated');
hold on;
semilogy(EbN0_dB, berTheory, 'r--', 'LineWidth', 1.5, 'DisplayName', 'QPSK Theoretical');

% Overlay BPSK theory for comparison
bpskTheory = 0.5 * erfc(sqrt(10.^(snrValues / 10)));
semilogy(snrValues, bpskTheory, 'k:', 'LineWidth', 1.2, 'DisplayName', 'BPSK Theory (ref)');

grid on;
xlabel('Eb/N0 (dB)');
ylabel('Bit Error Rate (BER)');
title('QPSK BER over AWGN Channel');
legend('Location', 'southwest');
ylim([1e-6, 1]);
hold off;

% ── Save ───────────────────────────────────────────────────────
if ~isfolder(p.results_dir), mkdir(p.results_dir); end
save(fullfile(p.results_dir, 'ber_awgn_qpsk.mat'), ...
     'snrValues', 'EbN0_dB', 'berSim', 'berTheory');
fprintf('Results saved to results/ber_awgn_qpsk.mat\n');
