% rician_k_factor_study.m
% SatLink-DT — Phase 4: Effect of Rician K-factor on BPSK BER.
% Sweeps K-factor at a fixed SNR to show LOS dominance effect.
% K=0 dB → Rayleigh (worst case),  K→∞ → pure AWGN (best case)
clc; clear; close all;
p = system_params();
rng(p.rng_seed);

numBits   = p.num_bits;
snr_dB    = 6;               % fixed operating SNR
K_values  = p.K_sweep;       % [0 2 5 10 15 20] dB
berValues = zeros(size(K_values));

% ── Simulation ─────────────────────────────────────────────────
for i = 1:length(K_values)
    bits             = generate_bits(numBits);
    txSymbols        = bpsk_modulate(bits);
    [fadedSymbols, ~] = rician_channel(txSymbols, K_values(i));
    rxSymbols        = awgn_channel(fadedSymbols, snr_dB);
    rxBits           = bpsk_demodulate(rxSymbols);
    berValues(i)     = calculate_ber(bits, rxBits);
end

% ── AWGN reference (K→∞ limit) ────────────────────────────────
snr_lin    = 10^(snr_dB / 10);
berAWGN    = 0.5 * erfc(sqrt(snr_lin));

% ── Display ────────────────────────────────────────────────────
T = table(K_values', berValues', ...
    'VariableNames', {'K_factor_dB', 'BER'});
disp(T);
fprintf('AWGN reference BER at SNR=%.0f dB: %.6f\n', snr_dB, berAWGN);

% ── Plot ───────────────────────────────────────────────────────
figure('Name', 'K-Factor Sensitivity');
semilogy(K_values, berValues, 'bo-', 'LineWidth', 1.5, 'DisplayName', 'Simulated');
hold on;
yline(berAWGN, 'r--', 'LineWidth', 1.2, 'DisplayName', 'AWGN Limit');
grid on;
xlabel('Rician K-factor (dB)');
ylabel('Bit Error Rate (BER)');
title(sprintf('K-Factor Sensitivity Study (SNR = %d dB)', snr_dB));
legend('Location', 'northeast');
hold off;

% ── Save ───────────────────────────────────────────────────────
if ~isfolder(p.results_dir), mkdir(p.results_dir); end
save(fullfile(p.results_dir, 'rician_k_factor_study.mat'), ...
     'K_values', 'berValues', 'berAWGN', 'snr_dB');
fprintf('Results saved to results/rician_k_factor_study.mat\n');
