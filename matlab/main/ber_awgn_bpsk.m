% ber_awgn_bpsk.m
% SatLink-DT — Phase 3: BER vs SNR for BPSK over AWGN.
% Compares simulated BER against theoretical Q-function curve.
clc; clear; close all;
p = system_params();
rng(p.rng_seed);

numBits   = p.num_bits;
snrValues = p.snr_values;    % 0:1:14 dB
berSim    = zeros(size(snrValues));

% ── Simulation ─────────────────────────────────────────────────
for i = 1:length(snrValues)
    bits      = generate_bits(numBits);
    txSymbols = bpsk_modulate(bits);
    rxSymbols = awgn_channel(txSymbols, snrValues(i));
    rxBits    = bpsk_demodulate(rxSymbols);
    berSim(i) = calculate_ber(bits, rxBits);
end

% ── Theoretical BER: Pe = Q(sqrt(2*SNR_linear)) = 0.5*erfc(sqrt(SNR)) ─
berTheory = 0.5 * erfc(sqrt(10.^(snrValues / 10)));

% ── Display ────────────────────────────────────────────────────
T = table(snrValues', berSim', berTheory', ...
    'VariableNames', {'SNR_dB', 'BER_Simulated', 'BER_Theoretical'});
disp(T);

% ── Plot ───────────────────────────────────────────────────────
figure('Name', 'BPSK over AWGN');
semilogy(snrValues, berSim,    'bo-', 'LineWidth', 1.5, 'DisplayName', 'Simulated');
hold on;
semilogy(snrValues, berTheory, 'r--', 'LineWidth', 1.5, 'DisplayName', 'Theoretical');
grid on;
xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');
title('BPSK BER over AWGN Channel');
legend('Location', 'southwest');
ylim([1e-6, 1]);
hold off;

% ── Save ───────────────────────────────────────────────────────
if ~isfolder(p.results_dir), mkdir(p.results_dir); end
save(fullfile(p.results_dir, 'ber_awgn_bpsk.mat'), ...
     'snrValues', 'berSim', 'berTheory');
fprintf('Results saved to results/ber_awgn_bpsk.mat\n');