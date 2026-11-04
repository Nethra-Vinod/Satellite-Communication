% compare_rician_channels.m
% SatLink-DT — Phase 5: BER comparison — AWGN vs Rician vs Equalized Rician.
%
% FIX: All three paths now share the SAME Rician channel realization
% per loop iteration. Previously the Rician-only and equalized paths
% drew independent h values — scientifically incorrect.
clc; clear; close all;
p = system_params();
rng(p.rng_seed);

numBits   = p.num_bits;
snrValues = p.snr_values;
K_dB      = p.K_dB_default;

berAWGN      = zeros(size(snrValues));
berRician    = zeros(size(snrValues));
berZF        = zeros(size(snrValues));
berMMSE      = zeros(size(snrValues));

% ── Simulation ─────────────────────────────────────────────────
for i = 1:length(snrValues)
    snr_dB     = snrValues(i);
    snr_lin    = 10^(snr_dB / 10);
    bits       = generate_bits(numBits);
    txSymbols  = bpsk_modulate(bits);

    % 1. AWGN only (no fading)
    rxAWGN        = awgn_channel(txSymbols, snr_dB);
    berAWGN(i)    = calculate_ber(bits, bpsk_demodulate(rxAWGN));

    % ONE shared channel draw for paths 2, 3, 4
    [fadedSymbols, h] = rician_channel(txSymbols, K_dB);
    rxFaded           = awgn_channel(fadedSymbols, snr_dB);
    signalPower       = mean(abs(fadedSymbols).^2);
    noise_var         = signalPower / snr_lin;

    % 2. Rician + AWGN, no equalization
    berRician(i)  = calculate_ber(bits, bpsk_demodulate(rxFaded));

    % 3. Rician + AWGN + ZF equalization
    eqZF          = zf_equalizer(rxFaded, h);
    berZF(i)      = calculate_ber(bits, bpsk_demodulate(eqZF));

    % 4. Rician + AWGN + MMSE equalization
    eqMMSE        = mmse_equalizer(rxFaded, h, noise_var);
    berMMSE(i)    = calculate_ber(bits, bpsk_demodulate(eqMMSE));
end

% ── Theoretical AWGN reference ────────────────────────────────
berTheoryAWGN = 0.5 * erfc(sqrt(10.^(snrValues / 10)));

% ── Display ────────────────────────────────────────────────────
T = table(snrValues', berAWGN', berRician', berZF', berMMSE', ...
    'VariableNames', {'SNR_dB','AWGN','Rician_NoEQ','ZF','MMSE'});
disp(T);

% ── Plot ───────────────────────────────────────────────────────
figure('Name', 'Channel Comparison');
semilogy(snrValues, berAWGN,      'k^-',  'LineWidth', 1.5, 'DisplayName', 'AWGN (Sim)');
hold on;
semilogy(snrValues, berTheoryAWGN,'k--',  'LineWidth', 1,   'DisplayName', 'AWGN (Theory)');
semilogy(snrValues, berRician,    'rs-',  'LineWidth', 1.5, 'DisplayName', 'Rician (No EQ)');
semilogy(snrValues, berZF,        'bo-',  'LineWidth', 1.5, 'DisplayName', 'Rician + ZF EQ');
semilogy(snrValues, berMMSE,      'gd-',  'LineWidth', 1.5, 'DisplayName', 'Rician + MMSE EQ');
grid on;
xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');
title(sprintf('BPSK Channel Comparison (K = %d dB)', K_dB));
legend('Location', 'southwest');
ylim([1e-5, 1]);
hold off;

% ── Save ───────────────────────────────────────────────────────
if ~isfolder(p.results_dir), mkdir(p.results_dir); end
save(fullfile(p.results_dir, 'compare_rician_channels.mat'), ...
     'snrValues', 'berAWGN', 'berRician', 'berZF', 'berMMSE', ...
     'berTheoryAWGN', 'K_dB');
fprintf('Results saved to results/compare_rician_channels.mat\n');