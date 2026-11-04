% compare_equalizers.m
% SatLink-DT — Phase 5: ZF vs MMSE equalizer performance comparison.
%
% Shows that MMSE is superior to ZF at low SNR (less noise amplification)
% and converges to ZF at high SNR. Both are tested over Rician fading.
clc; clear; close all;
p = system_params();
rng(p.rng_seed);

numBits   = p.num_bits;
snrValues = p.snr_values;
K_dB      = p.K_dB_default;

berNoEQ  = zeros(size(snrValues));
berZF    = zeros(size(snrValues));
berMMSE  = zeros(size(snrValues));

% ── Simulation ─────────────────────────────────────────────────
for i = 1:length(snrValues)
    snr_dB  = snrValues(i);
    snr_lin = 10^(snr_dB / 10);
    bits    = generate_bits(numBits);

    txSymbols         = bpsk_modulate(bits);
    [fadedSymbols, h] = rician_channel(txSymbols, K_dB);
    rxSymbols         = awgn_channel(fadedSymbols, snr_dB);

    signalPower = mean(abs(fadedSymbols).^2);
    noise_var   = signalPower / snr_lin;

    % No equalization
    berNoEQ(i) = calculate_ber(bits, bpsk_demodulate(rxSymbols));

    % ZF (ignores noise)
    eqZF      = zf_equalizer(rxSymbols, h);
    berZF(i)  = calculate_ber(bits, bpsk_demodulate(eqZF));

    % MMSE (noise-aware)
    eqMMSE     = mmse_equalizer(rxSymbols, h, noise_var);
    berMMSE(i) = calculate_ber(bits, bpsk_demodulate(eqMMSE));
end

% ── AWGN theoretical reference ─────────────────────────────────
berAWGN_theory = 0.5 * erfc(sqrt(10.^(snrValues / 10)));

% ── Display ────────────────────────────────────────────────────
T = table(snrValues', berNoEQ', berZF', berMMSE', ...
    'VariableNames', {'SNR_dB', 'No_EQ', 'ZF', 'MMSE'});
disp(T);

% ── Plot ───────────────────────────────────────────────────────
figure('Name', 'ZF vs MMSE Equalizer Comparison');
semilogy(snrValues, berNoEQ,       'rs-',  'LineWidth', 1.5, 'DisplayName', 'No Equalization');
hold on;
semilogy(snrValues, berZF,         'bo-',  'LineWidth', 1.5, 'DisplayName', 'ZF Equalizer');
semilogy(snrValues, berMMSE,       'gd-',  'LineWidth', 1.5, 'DisplayName', 'MMSE Equalizer');
semilogy(snrValues, berAWGN_theory,'k--',  'LineWidth', 1.2, 'DisplayName', 'AWGN Bound');
grid on;
xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');
title(sprintf('ZF vs MMSE Equalizer Comparison (K = %d dB)', K_dB));
legend('Location', 'southwest');
ylim([1e-5, 1]);
hold off;

% ── Save ───────────────────────────────────────────────────────
if ~isfolder(p.results_dir), mkdir(p.results_dir); end
save(fullfile(p.results_dir, 'compare_equalizers.mat'), ...
     'snrValues', 'berNoEQ', 'berZF', 'berMMSE', 'berAWGN_theory', 'K_dB');
fprintf('Results saved to results/compare_equalizers.mat\n');
