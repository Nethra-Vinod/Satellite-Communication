% ber_doppler_bpsk.m
% SatLink-DT — Phase 6: BER vs SNR under Doppler Shift
%
% Compares BPSK over AWGN with:
% 1. Uncompensated Doppler shift (catastrophic failure).
% 2. Perfectly compensated Doppler.
% 3. Imperfectly compensated Doppler (residual frequency offset).
clc; clear; close all;
addpath(genpath(fileparts(fileparts(mfilename('fullpath')))));
p = system_params();
rng(p.rng_seed);

numBits   = p.num_bits;
snrValues = p.snr_values;

% Physics parameters
fs_Hz     = 1e6;       % 1 Msps
fc_Hz     = p.freq_Hz; % 12 GHz
v_leo     = 7580;      % 7.58 km/s
v_rel     = v_leo * 0.5;
fd_Hz     = (v_rel / p.c_mps) * fc_Hz; % Actual Doppler shift
fd_err_Hz = 1000;      % 1 kHz residual error in estimation (0.1% of symbol rate)

berAWGN      = zeros(size(snrValues));
berUncomp    = zeros(size(snrValues));
berPerfect   = zeros(size(snrValues));
berImperfect = zeros(size(snrValues));

% ── Simulation ─────────────────────────────────────────────────
for i = 1:length(snrValues)
    snr_dB    = snrValues(i);
    bits      = generate_bits(numBits);
    txSymbols = bpsk_modulate(bits);
    
    % 1. Baseline AWGN
    rxAWGN = awgn_channel(txSymbols, snr_dB);
    berAWGN(i) = calculate_ber(bits, bpsk_demodulate(rxAWGN));
    
    % 2. Doppler Channel
    [rxDoppler_clean, ~] = doppler_channel(txSymbols, fd_Hz, fs_Hz);
    rxDoppler = awgn_channel(rxDoppler_clean, snr_dB);
    
    % Uncompensated demodulation
    berUncomp(i) = calculate_ber(bits, bpsk_demodulate(rxDoppler));
    
    % 3. Perfect Compensation
    compPerfect = doppler_compensator(rxDoppler, fd_Hz, fs_Hz);
    berPerfect(i) = calculate_ber(bits, bpsk_demodulate(compPerfect));
    
    % 4. Imperfect Compensation (residual fd_err)
    compImperfect = doppler_compensator(rxDoppler, fd_Hz - fd_err_Hz, fs_Hz);
    berImperfect(i) = calculate_ber(bits, bpsk_demodulate(compImperfect));
end

% ── Theoretical ────────────────────────────────────────────────
berTheoryAWGN = 0.5 * erfc(sqrt(10.^(snrValues / 10)));

% ── Display ────────────────────────────────────────────────────
T = table(snrValues', berAWGN', berUncomp', berPerfect', berImperfect', ...
    'VariableNames', {'SNR_dB','AWGN','Uncompensated','Perfect_Comp','Residual_Error'});
disp(T);

% ── Plot ───────────────────────────────────────────────────────
figure('Name', 'Doppler Effect on BER');
semilogy(snrValues, berTheoryAWGN, 'k--', 'LineWidth', 1.5, 'DisplayName', 'Theory (AWGN)');
hold on;
semilogy(snrValues, berUncomp,     'rs-', 'LineWidth', 1.5, 'DisplayName', 'Uncompensated');
semilogy(snrValues, berPerfect,    'bo-', 'LineWidth', 1.5, 'DisplayName', 'Perfect Comp.');
semilogy(snrValues, berImperfect,  'm^-', 'LineWidth', 1.5, 'DisplayName', sprintf('Residual Err (%d Hz)', fd_err_Hz));
grid on;
xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');
title(sprintf('BPSK Doppler Compensation (f_d = %.1f kHz)', fd_Hz/1e3));
legend('Location', 'southwest');
ylim([1e-5, 1]);
hold off;

% ── Save ───────────────────────────────────────────────────────
if ~isfolder(p.results_dir), mkdir(p.results_dir); end
save(fullfile(p.results_dir, 'ber_doppler_bpsk.mat'), ...
     'snrValues', 'berAWGN', 'berUncomp', 'berPerfect', 'berImperfect', 'fd_Hz', 'fd_err_Hz');
fprintf('Results saved to results/ber_doppler_bpsk.mat\n');
