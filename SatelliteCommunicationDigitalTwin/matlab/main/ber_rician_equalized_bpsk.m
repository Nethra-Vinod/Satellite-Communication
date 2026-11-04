% ber_rician_equalized_bpsk.m
% SatLink-DT — Phase 5: BER for BPSK over Rician fading with equalization.
% Compares ZF and MMSE equalizers against unequalized Rician baseline.
clc; clear; close all;
p = system_params();
rng(p.rng_seed);

numBits   = p.num_bits;
snrValues = p.snr_values;
K_dB      = p.K_dB_default;

berRician = zeros(size(snrValues));
berZF     = zeros(size(snrValues));
berMMSE   = zeros(size(snrValues));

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
    berRician(i) = calculate_ber(bits, bpsk_demodulate(rxSymbols));

    % ZF equalization
    eqZF      = zf_equalizer(rxSymbols, h);
    berZF(i)  = calculate_ber(bits, bpsk_demodulate(eqZF));

    % MMSE equalization
    eqMMSE      = mmse_equalizer(rxSymbols, h, noise_var);
    berMMSE(i)  = calculate_ber(bits, bpsk_demodulate(eqMMSE));
end

% ── Display ────────────────────────────────────────────────────
T = table(snrValues', berRician', berZF', berMMSE', ...
    'VariableNames', {'SNR_dB', 'Rician_NoEQ', 'ZF_EQ', 'MMSE_EQ'});
disp(T);

% ── Plot ───────────────────────────────────────────────────────
figure('Name', 'Rician Equalization Comparison');
semilogy(snrValues, berRician, 'rs-',  'LineWidth', 1.5, 'DisplayName', 'Rician (No EQ)');
hold on;
semilogy(snrValues, berZF,    'bo-',  'LineWidth', 1.5, 'DisplayName', 'ZF Equalized');
semilogy(snrValues, berMMSE,  'gd-',  'LineWidth', 1.5, 'DisplayName', 'MMSE Equalized');
grid on;
xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');
title(sprintf('BPSK Rician Fading — Equalization Comparison (K = %d dB)', K_dB));
legend('Location', 'southwest');
ylim([1e-5, 1]);
hold off;

% ── Save ───────────────────────────────────────────────────────
if ~isfolder(p.results_dir), mkdir(p.results_dir); end
save(fullfile(p.results_dir, 'ber_rician_equalized_bpsk.mat'), ...
     'snrValues', 'berRician', 'berZF', 'berMMSE', 'K_dB');
fprintf('Results saved to results/ber_rician_equalized_bpsk.mat\n');