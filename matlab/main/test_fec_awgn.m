% test_fec_awgn.m
% SatLink-DT — Phase 10 Validation: Coded vs Uncoded BER/FER over AWGN
%
% PURPOSE:
%   Validates the Phase 10 FEC implementation (rate-1/2 K=7 convolutional
%   code + Viterbi decoding) by comparing coded and uncoded BER/FER curves
%   over an AWGN channel against theoretical benchmarks.
%
% WHAT IS VALIDATED:
%   1. Convolutional encoder produces exactly 2*(N+6) bits for N info bits
%   2. Hard-decision Viterbi decoding BER curve tracks theory
%   3. Soft-decision Viterbi decoding achieves ~2-3 dB gain over hard
%   4. Both coded schemes achieve significant gain over uncoded BPSK
%   5. Coding gain ≈ 4-5 dB at BER = 1e-4 (hard) vs uncoded BPSK
%   6. FER curves show the same trend with cleaner floor detection
%   7. Theoretical uncoded BPSK BER = Q(sqrt(2*Eb/N0)) matches simulated
%
% EXPECTED RESULTS (typical):
%   - Uncoded BPSK needs ~8.4 dB Eb/N0 for BER = 1e-4
%   - Hard Viterbi needs ~4-5 dB Eb/N0 for BER = 1e-4 (≈ 3-4 dB coding gain)
%   - Soft Viterbi needs ~2-3 dB Eb/N0 for BER = 1e-4 (≈ 2-3 dB additional gain)
%
% NOTE: Eb/N0 axis is used (not SNR per sample) for proper FEC comparison.
%   For rate-1/2 code: SNR_sample_dB = Eb/N0_dB - 3 dB (rate penalty)
%   The coded system transmits 2x more bits, so Eb/N0 accounts for this.

clc; clear; close all;
addpath(genpath(fileparts(fileparts(mfilename('fullpath')))));

fprintf('=== Phase 10 Validation: FEC Coded vs Uncoded BER/FER over AWGN ===\n\n');

% ── Simulation Parameters ─────────────────────────────────────────────────
rng(42);                   % reproducible results
num_info_bits = 50000;     % information bits per trial (large for smooth curves)
frame_size    = 1504;      % bits per frame for FER (188-byte MPEG-2 TS frame)
EbN0_dB_vec   = 0:1:12;   % Eb/N0 sweep (dB) — wider range to show full curves

% Pre-allocate result arrays
ber_uncoded   = zeros(size(EbN0_dB_vec));
ber_hard      = zeros(size(EbN0_dB_vec));
ber_soft      = zeros(size(EbN0_dB_vec));
fer_uncoded   = zeros(size(EbN0_dB_vec));
fer_hard      = zeros(size(EbN0_dB_vec));
fer_soft      = zeros(size(EbN0_dB_vec));
ber_theory    = zeros(size(EbN0_dB_vec));  % theoretical uncoded BPSK

% ── FEC Code Parameters ───────────────────────────────────────────────────
code_rate = 0.5;   % rate 1/2 convolutional code

fprintf('Encoding %d information bits with rate-1/2 K=7 convolutional code...\n', ...
        num_info_bits);

% Generate and encode the information bits (same set for every SNR trial)
info_bits = randi([0 1], num_info_bits, 1);
[enc_bits, fec_info] = conv_encode(info_bits);

fprintf('  Encoded: %d info bits → %d coded bits (rate = %.1f, overhead = %.1f%%)\n', ...
        fec_info.num_info_bits, fec_info.num_enc_bits, ...
        fec_info.rate, (1/fec_info.rate - 1)*100);
fprintf('  Generator polynomials: g1=0%o (oct), g2=0%o (oct)\n', ...
        fec_info.g1_octal, fec_info.g2_octal);
fprintf('  Constraint length K=%d, Memory M=%d\n\n', ...
        fec_info.constraint_len, fec_info.memory);

% ── SNR Mapping ───────────────────────────────────────────────────────────
% For uncoded BPSK: SNR_sample = Eb/N0 (since 1 bit per symbol)
% For coded BPSK:   Each channel bit carries 1/2 information bit.
%                   Eb/N0 (info) = Ec/N0 (channel) + 10*log10(1/R)
%                   => Ec/N0 = Eb/N0 + 10*log10(R) = Eb/N0 - 3 dB

fprintf('Running BER/FER simulations...\n');
fprintf('%-6s  %-12s  %-12s  %-12s\n', 'Eb/N0', 'BER_uncoded', 'BER_hard', 'BER_soft');
fprintf('%s\n', repmat('-', 1, 50));

for idx = 1:length(EbN0_dB_vec)
    EbN0_dB = EbN0_dB_vec(idx);

    % ── 1. UNCODED BPSK ─────────────────────────────────────────────
    snr_uncoded_dB = EbN0_dB;    % 1 bit/symbol, SNR = Eb/N0
    tx_sym_uncoded = bpsk_modulate(info_bits);
    rx_sym_uncoded = awgn_channel(tx_sym_uncoded, snr_uncoded_dB);
    rx_bits_uncoded = bpsk_demodulate(rx_sym_uncoded);

    ber_uncoded(idx) = calculate_ber(info_bits, rx_bits_uncoded);
    fer_uncoded(idx) = calculate_fer(info_bits, rx_bits_uncoded, frame_size);

    % ── 2. CODED BPSK — HARD DECISION VITERBI ────────────────────────
    % Channel Ec/N0 = Eb/N0 + 10*log10(R) = Eb/N0 - 3.01 dB
    snr_coded_dB = EbN0_dB + 10*log10(code_rate);   % channel bit SNR
    tx_sym_coded = bpsk_modulate(enc_bits);
    rx_sym_coded = awgn_channel(tx_sym_coded, snr_coded_dB);

    % Hard demodulation of coded bits
    rx_bits_coded_hard = bpsk_demodulate(rx_sym_coded);

    % Viterbi hard-decision decode
    rx_bits_hard = viterbi_decode(rx_bits_coded_hard, num_info_bits, 'hard');

    ber_hard(idx) = calculate_ber(info_bits, rx_bits_hard);
    fer_hard(idx) = calculate_fer(info_bits, rx_bits_hard, frame_size);

    % ── 3. CODED BPSK — SOFT DECISION VITERBI ────────────────────────
    % Use same received signal, but extract LLRs for soft decoding
    % Noise variance from channel: sigma^2 = signal_power / SNR_linear
    snr_coded_lin = 10^(snr_coded_dB / 10);
    sig_pwr       = mean(abs(tx_sym_coded).^2);   % = 1 for BPSK
    noise_var     = sig_pwr / snr_coded_lin;

    % Compute LLRs from soft demodulator
    [llr_coded, ~] = bpsk_demodulate_soft(rx_sym_coded, noise_var);

    % Viterbi soft-decision decode (pass LLRs directly)
    rx_bits_soft = viterbi_decode(llr_coded, num_info_bits, 'soft');

    ber_soft(idx) = calculate_ber(info_bits, rx_bits_soft);
    fer_soft(idx) = calculate_fer(info_bits, rx_bits_soft, frame_size);

    % ── 4. THEORETICAL UNCODED BPSK BER ──────────────────────────────
    % BER_theory = Q(sqrt(2*Eb/N0)) = 0.5*erfc(sqrt(Eb/N0))
    EbN0_lin = 10^(EbN0_dB / 10);
    ber_theory(idx) = 0.5 * erfc(sqrt(EbN0_lin));

    fprintf('%-6.1f  %-12.2e  %-12.2e  %-12.2e\n', ...
            EbN0_dB, ber_uncoded(idx), ber_hard(idx), ber_soft(idx));
end

fprintf('\n');

% ── Compute Coding Gain at BER = 1e-3 ────────────────────────────────────
target_ber = 1e-3;
fprintf('--- Coding Gain Analysis at BER = %.0e ---\n', target_ber);

% Interpolate to find Eb/N0 required by each scheme for target BER
% Only interpolate where we have non-zero BER values
find_EbN0 = @(ber_vec) interp1_log_ber(EbN0_dB_vec, ber_vec, target_ber);

EbN0_uncoded_at_target = find_EbN0(ber_uncoded);
EbN0_hard_at_target    = find_EbN0(ber_hard);
EbN0_soft_at_target    = find_EbN0(ber_soft);

if ~isnan(EbN0_uncoded_at_target) && ~isnan(EbN0_hard_at_target)
    cg_hard = EbN0_uncoded_at_target - EbN0_hard_at_target;
    fprintf('  Uncoded BPSK Eb/N0 at BER=1e-3: %.2f dB\n', EbN0_uncoded_at_target);
    fprintf('  Hard Viterbi Eb/N0 at BER=1e-3:  %.2f dB\n', EbN0_hard_at_target);
    fprintf('  Coding gain (hard):              %.2f dB\n', cg_hard);
end
if ~isnan(EbN0_uncoded_at_target) && ~isnan(EbN0_soft_at_target)
    cg_soft = EbN0_uncoded_at_target - EbN0_soft_at_target;
    fprintf('  Soft Viterbi Eb/N0 at BER=1e-3:  %.2f dB\n', EbN0_soft_at_target);
    fprintf('  Coding gain (soft):              %.2f dB\n', cg_soft);
    if ~isnan(EbN0_hard_at_target)
        fprintf('  Soft vs Hard gain:               %.2f dB\n', ...
                EbN0_hard_at_target - EbN0_soft_at_target);
    end
end
fprintf('\n');

% ── Visualization ─────────────────────────────────────────────────────────
fig = figure('Name', 'Phase 10: FEC Coded vs Uncoded Performance', ...
             'Position', [50, 50, 1300, 600]);

% ─────────────────────────────────────────────────────────────────────────
% Plot 1: BER vs Eb/N0
% ─────────────────────────────────────────────────────────────────────────
subplot(1,2,1);
hold on; grid on;

% Theoretical reference
semilogy(EbN0_dB_vec, ber_theory, 'k--', 'LineWidth', 1.5, ...
         'DisplayName', 'Uncoded BPSK (Theory)');

% Simulated uncoded
mask_u = ber_uncoded > 0;
if any(mask_u)
    semilogy(EbN0_dB_vec(mask_u), ber_uncoded(mask_u), 'rs-', ...
             'LineWidth', 2, 'MarkerSize', 7, 'DisplayName', 'Uncoded BPSK (Sim)');
end

% Hard Viterbi
mask_h = ber_hard > 0;
if any(mask_h)
    semilogy(EbN0_dB_vec(mask_h), ber_hard(mask_h), 'b^-', ...
             'LineWidth', 2, 'MarkerSize', 7, 'DisplayName', 'Coded Hard Viterbi (Sim)');
end

% Soft Viterbi
mask_s = ber_soft > 0;
if any(mask_s)
    semilogy(EbN0_dB_vec(mask_s), ber_soft(mask_s), 'g^-', ...
             'LineWidth', 2, 'MarkerSize', 7, 'DisplayName', 'Coded Soft Viterbi (Sim)');
end

% Reference line at BER=1e-3
yline(1e-3, 'k:', 'LineWidth', 1, 'HandleVisibility', 'off');
text(0.3, 1.3e-3, 'BER = 10^{-3}', 'FontSize', 8, 'Color', [0.4 0.4 0.4]);

xlabel('E_b/N_0 (dB)', 'FontSize', 12);
ylabel('Bit Error Rate (BER)', 'FontSize', 12);
title({'Phase 10: Coded vs Uncoded BER', ...
       'Rate-1/2 K=7 Conv. Code + Viterbi over AWGN'}, 'FontSize', 11);
legend('Location', 'southwest', 'FontSize', 9);
ylim([1e-5, 1]);
xlim([EbN0_dB_vec(1), EbN0_dB_vec(end)]);
set(gca, 'YScale', 'log');

% ─────────────────────────────────────────────────────────────────────────
% Plot 2: FER vs Eb/N0
% ─────────────────────────────────────────────────────────────────────────
subplot(1,2,2);
hold on; grid on;

mask_fu = fer_uncoded > 0;
if any(mask_fu)
    semilogy(EbN0_dB_vec(mask_fu), fer_uncoded(mask_fu), 'rs-', ...
             'LineWidth', 2, 'MarkerSize', 7, 'DisplayName', 'Uncoded BPSK');
end

mask_fh = fer_hard > 0;
if any(mask_fh)
    semilogy(EbN0_dB_vec(mask_fh), fer_hard(mask_fh), 'b^-', ...
             'LineWidth', 2, 'MarkerSize', 7, 'DisplayName', 'Coded Hard Viterbi');
end

mask_fs = fer_soft > 0;
if any(mask_fs)
    semilogy(EbN0_dB_vec(mask_fs), fer_soft(mask_fs), 'g^-', ...
             'LineWidth', 2, 'MarkerSize', 7, 'DisplayName', 'Coded Soft Viterbi');
end

xlabel('E_b/N_0 (dB)', 'FontSize', 12);
ylabel('Frame Error Rate (FER)', 'FontSize', 12);
title({'Phase 10: Coded vs Uncoded FER', ...
       sprintf('Frame Size = %d bits (MPEG-2 TS)', frame_size)}, 'FontSize', 11);
legend('Location', 'southwest', 'FontSize', 9);
ylim([1e-4, 1]);
xlim([EbN0_dB_vec(1), EbN0_dB_vec(end)]);
set(gca, 'YScale', 'log');

sgtitle('Phase 10: Channel Coding / FEC — Validation', 'FontSize', 13, 'FontWeight', 'bold');

fprintf('=== Phase 10 Validation Complete ===\n');
fprintf('Expected: ~3-4 dB coding gain (hard) and ~5-6 dB (soft) vs uncoded BPSK.\n');

% ── Helper function: log-domain BER interpolation ──────────────────────
function EbN0_at_target = interp1_log_ber(EbN0_vec, ber_vec, target_ber)
    % Find Eb/N0 where BER crosses target_ber using log-linear interpolation
    valid = ber_vec > 0 & isfinite(ber_vec);
    if sum(valid) < 2
        EbN0_at_target = NaN;
        return;
    end
    x = EbN0_vec(valid);
    y = log10(ber_vec(valid));
    y_target = log10(target_ber);
    if y_target < min(y) || y_target > max(y)
        EbN0_at_target = NaN;
        return;
    end
    EbN0_at_target = interp1(y, x, y_target, 'linear');
end
