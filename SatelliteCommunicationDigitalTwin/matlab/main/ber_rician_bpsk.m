% ber_rician_bpsk.m
% SatLink-DT — Phase 4: BER vs SNR for BPSK over Rician fading + AWGN.
% Adds theoretical Rician BER reference curve.
%
% Theoretical BER for BPSK over Rician fading (flat, coherent):
%   Pe(K, γb) = Q1(√(2K), √(2(K+γb))) × correction factor (Nuttall form)
%
% Closed-form approximation used here (exact for flat Rician):
%   Pe ≈ 0.5*(1 - sqrt(γb/(K+1+γb)) * exp(-K*γb/(K+1+γb)))
% where γb = SNR_linear (Eb/N0 for BPSK, since 1 bit/symbol).

clc; clear; close all;
p = system_params();
rng(p.rng_seed);

numBits   = p.num_bits;
snrValues = p.snr_values;
K_dB      = p.K_dB_default;
K         = 10^(K_dB / 10);    % linear K-factor
berSim    = zeros(size(snrValues));

% ── Simulation ─────────────────────────────────────────────────
for i = 1:length(snrValues)
    bits             = generate_bits(numBits);
    txSymbols        = bpsk_modulate(bits);
    [fadedSymbols, ~] = rician_channel(txSymbols, K_dB);
    rxSymbols        = awgn_channel(fadedSymbols, snrValues(i));
    rxBits           = bpsk_demodulate(rxSymbols);
    berSim(i)        = calculate_ber(bits, rxBits);
end

% ── Theoretical Rician BER (flat fading, coherent BPSK) ────────
snr_lin   = 10.^(snrValues / 10);
% MGF-based exact formula for BPSK BER over Rician flat fading:
%   Pe = Q_1(sqrt(2K), sqrt(2*(K+1)*snr_lin / (1+snr_lin)))
%        ... approximated via the closed-form below (Proakis eq. 14-4-15)
gamma_b   = snr_lin;
berTheory = 0.5 * (1 - sqrt(gamma_b ./ (K + 1 + gamma_b)) .* ...
            exp(-K * gamma_b ./ (K + 1 + gamma_b)));

% ── Display ────────────────────────────────────────────────────
T = table(snrValues', berSim', berTheory', ...
    'VariableNames', {'SNR_dB', 'BER_Simulated', 'BER_Theory_Rician'});
disp(T);

% ── Plot ───────────────────────────────────────────────────────
figure('Name', sprintf('BPSK over Rician (K=%.0f dB)', K_dB));
semilogy(snrValues, berSim,    'bo-', 'LineWidth', 1.5, 'DisplayName', 'Simulated');
hold on;
semilogy(snrValues, berTheory, 'r--', 'LineWidth', 1.5, 'DisplayName', ...
         sprintf('Theoretical (K=%.0f dB)', K_dB));
grid on;
xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');
title(sprintf('BPSK over Rician Fading (K = %d dB)', K_dB));
legend('Location', 'southwest');
ylim([1e-5, 1]);
hold off;

% ── Save ───────────────────────────────────────────────────────
if ~isfolder(p.results_dir), mkdir(p.results_dir); end
save(fullfile(p.results_dir, 'ber_rician_bpsk.mat'), ...
     'snrValues', 'berSim', 'berTheory', 'K_dB');
fprintf('Results saved to results/ber_rician_bpsk.mat\n');