% test_image_transmission.m
% SatLink-DT — Phase 11 Validation: End-to-End Image Transmission
%
% Demonstrates complete satellite communication chain transmitting and
% recovering a real image via the Phase 9 dynamic satellite channel.
%
% ─── Full Signal Pipeline ────────────────────────────────────────────────
%
%  TRANSMITTER
%    cameraman.tif (64×64 crop)
%      → image_to_bits()          pixel bytes → bit stream
%      → [FEC] conv_encode()      rate-1/2 K=7 convolutional encoding
%      → bpsk_modulate()          BPSK: 0→-1, 1→+1
%
%  CHANNEL  (Phase 9 — dynamic_satellite_channel)
%      → satellite_link_budget()  free-space path loss + SNR
%      → rain_attenuation()       atmospheric rain fade
%      → rician_channel()         Rician LOS/multipath fading (K=10 dB)
%      → doppler_channel()        Doppler phase rotation (LEO orbit)
%      → awgn_channel()           thermal noise at derived SNR
%
%  RECEIVER
%      → doppler_compensator()    inverse Doppler phase rotation
%      → mmse_equalizer()         Rician channel inversion with CSI
%      → [UNCODED] bpsk_demodulate()     hard-decision → bits
%      → [FEC]     bpsk_demodulate_soft()  LLR extraction
%               → viterbi_decode('soft')   Viterbi ML decoding → bits
%      → bits_to_image()          bit stream → reconstructed pixel matrix
%
% ─── What is validated ───────────────────────────────────────────────────
%   1. Encoder/decoder round-trip fidelity (zero-noise sanity check)
%   2. UNCODED image transmission quality: PSNR, SSIM, BER, FER
%   3. CODED   image transmission quality: PSNR, SSIM, BER, FER
%   4. Visual comparison: original | uncoded | coded
%   5. PSNR & SSIM vs SNR sweep (fixed channel, varying Eb/N0)
%
% ─── Channel conditions ──────────────────────────────────────────────────
%   Distance      : 5000 km  (nominal LEO/MEO)
%   Rain rate     : 5 mm/hr  (moderate)
%   Relative vel. : 7500 m/s (LEO orbital velocity)
%   Effective path: 5 km     (rain cell)
%   Rician K      : 10 dB    (strong LOS, typical satellite)
%   Tx power      : 0.5 W    (stress-tested, same as Phase 9 validation)

clc; clear; close all;
addpath(genpath(fileparts(fileparts(mfilename('fullpath')))));
p = system_params();

fprintf('============================================================\n');
fprintf(' Phase 11: End-to-End Satellite Image Transmission\n');
fprintf('============================================================\n\n');

% ── Simulation parameters ─────────────────────────────────────────────
rng(42);
p.tx_power_W = 0.5;      % stress the link into BER-visible region
fs_Hz        = 10e6;     % 10 MHz symbol rate
frame_size   = 512;      % bits per FER frame (smaller = tighter metric)

% Channel parameters (fixed for image test)
distance_m     = 5000e3;  % 5000 km
rain_rate_mmhr = 5;       % moderate rain
v_rel_mps      = 7500;    % LEO orbital velocity
eff_path_km    = 5;       % rain cell depth
K_dB           = 10;      % Rician K-factor

% =========================================================================
% STEP 1 — Load image and convert to bits
% =========================================================================
fprintf('--- Step 1: Loading Image ---\n');

% Load the built-in cameraman.tif (256×256) and crop to 64×64 for speed.
% 64×64 = 4096 pixels = 32768 bits → manageable Viterbi trellis depth.
img_struct = load_test_image();   % uses MATLAB built-in cameraman.tif
orig_pixels_full = img_struct.pixels;

% Crop to 64×64 from top-left corner
CROP_ROWS = 64;
CROP_COLS = 64;
orig_pixels = orig_pixels_full(1:CROP_ROWS, 1:CROP_COLS);

fprintf('   Image: cameraman.tif cropped to %d×%d = %d pixels\n', ...
        CROP_ROWS, CROP_COLS, CROP_ROWS*CROP_COLS);

[bits_orig, meta] = image_to_bits(orig_pixels);
num_info_bits = meta.num_bits;
fprintf('   Total information bits: %d\n\n', num_info_bits);

% =========================================================================
% STEP 2 — Sanity check: zero-noise round-trip
% =========================================================================
fprintf('--- Step 2: Zero-Noise Round-Trip Sanity Check ---\n');
[enc_bits_test, ~] = conv_encode(bits_orig);
decoded_test       = viterbi_decode(enc_bits_test, num_info_bits, 'hard');
rt_errors = sum(decoded_test ~= bits_orig);
fprintf('   Encoder → Decoder round-trip errors (no channel): %d\n', rt_errors);
if rt_errors == 0
    fprintf('   ✓ FEC round-trip PASSED\n\n');
else
    fprintf('   ✗ FEC round-trip FAILED — check encoder/decoder\n\n');
end

% =========================================================================
% STEP 3 — Encode for coded path
% =========================================================================
[enc_bits, fec_info] = conv_encode(bits_orig);
fprintf('--- Step 3: FEC Encoding ---\n');
fprintf('   Rate: %.1f,  K=%d,  %d info bits → %d coded bits\n\n', ...
        fec_info.rate, fec_info.constraint_len, ...
        fec_info.num_info_bits, fec_info.num_enc_bits);

% =========================================================================
% STEP 4 — Modulate both paths
% =========================================================================
txSym_uncoded = bpsk_modulate(bits_orig);   % uncoded BPSK symbols
txSym_coded   = bpsk_modulate(enc_bits);    % coded BPSK symbols

% =========================================================================
% STEP 5 — Transmit through Phase 9 dynamic satellite channel
% =========================================================================
fprintf('--- Step 4: Transmitting through Dynamic Satellite Channel ---\n');
fprintf('   Distance   : %.0f km\n', distance_m/1e3);
fprintf('   Rain rate  : %.1f mm/hr\n', rain_rate_mmhr);
fprintf('   Velocity   : %.0f m/s (LEO)\n', v_rel_mps);
fprintf('   Rician K   : %.0f dB\n', K_dB);

% Uncoded path
[rx_uncoded, m_u] = dynamic_satellite_channel(txSym_uncoded, fs_Hz, ...
                        distance_m, rain_rate_mmhr, v_rel_mps, eff_path_km, K_dB, p);

% Coded path — same channel realisation parameters (different rng call)
rng(42);  % reset seed to get same Rician/AWGN realisation for coded path
[rx_coded, m_c]   = dynamic_satellite_channel(txSym_coded, fs_Hz, ...
                        distance_m, rain_rate_mmhr, v_rel_mps, eff_path_km, K_dB, p);

fprintf('   Channel SNR (uncoded path): %.2f dB\n', m_u.SNR_dB);
fprintf('   FSPL: %.1f dB  |  Rain atten: %.2f dB  |  Doppler: %.1f Hz\n\n', ...
        m_u.fspl_dB, m_u.atten_dB, m_u.fd_Hz);

% =========================================================================
% STEP 6 — Receiver DSP + Demodulation
% =========================================================================
fprintf('--- Step 5: Receiver DSP + Demodulation ---\n');

% ── Uncoded receiver ──────────────────────────────────────────────────
noise_var_u = mean(abs(txSym_uncoded).^2) / 10^(m_u.SNR_dB / 10);

rx_dsp_u = mmse_equalizer( ...
               doppler_compensator(rx_uncoded, m_u.fd_Hz, fs_Hz), ...
               m_u.h, noise_var_u);

rx_bits_uncoded = bpsk_demodulate(rx_dsp_u);

% ── Coded receiver (soft Viterbi) ─────────────────────────────────────
noise_var_c = mean(abs(txSym_coded).^2) / 10^(m_c.SNR_dB / 10);

rx_dsp_c = mmse_equalizer( ...
               doppler_compensator(rx_coded, m_c.fd_Hz, fs_Hz), ...
               m_c.h, noise_var_c);

[llr_c, ~]      = bpsk_demodulate_soft(rx_dsp_c, noise_var_c);
rx_bits_coded   = viterbi_decode(llr_c, num_info_bits, 'soft');

% =========================================================================
% STEP 7 — Reconstruct images from received bits
% =========================================================================
fprintf('--- Step 6: Reconstructing Images ---\n');

[recon_uncoded, clip_u] = bits_to_image(rx_bits_uncoded, CROP_ROWS, CROP_COLS);
[recon_coded,   clip_c] = bits_to_image(rx_bits_coded,   CROP_ROWS, CROP_COLS);

fprintf('   Uncoded path: %d hard-bit clips (expected 0)\n', clip_u);
fprintf('   Coded path:   %d hard-bit clips (expected 0)\n\n', clip_c);

% =========================================================================
% STEP 8 — Compute BER, FER, PSNR, SSIM
% =========================================================================
fprintf('--- Step 7: Quality Metrics ---\n');

ber_uncoded = calculate_ber(bits_orig, rx_bits_uncoded);
ber_coded   = calculate_ber(bits_orig, rx_bits_coded);

fer_uncoded = calculate_fer(bits_orig, rx_bits_uncoded, frame_size);
fer_coded   = calculate_fer(bits_orig, rx_bits_coded,   frame_size);

[psnr_uncoded, mse_u] = calculate_psnr(orig_pixels, recon_uncoded);
[psnr_coded,   mse_c] = calculate_psnr(orig_pixels, recon_coded);

[ssim_uncoded, ~] = calculate_ssim(orig_pixels, recon_uncoded);
[ssim_coded,   ~] = calculate_ssim(orig_pixels, recon_coded);

fprintf('\n');
fprintf('  %-22s  %12s  %12s\n', 'Metric', 'Uncoded', 'Coded+FEC');
fprintf('  %s\n', repmat('-', 1, 50));
fprintf('  %-22s  %12.2e  %12.2e\n', 'BER',          ber_uncoded,  ber_coded);
fprintf('  %-22s  %12.2e  %12.2e\n', 'FER',          fer_uncoded,  fer_coded);
fprintf('  %-22s  %12.2f  %12.2f\n', 'PSNR (dB)',    psnr_uncoded, psnr_coded);
fprintf('  %-22s  %12.4f  %12.4f\n', 'SSIM',         ssim_uncoded, ssim_coded);
fprintf('  %-22s  %12.1f  %12.1f\n', 'MSE',          mse_u,        mse_c);
fprintf('  %-22s  %12.2f  %12.2f dB\n', 'Channel SNR', m_u.SNR_dB, m_c.SNR_dB);
fprintf('\n');

% =========================================================================
% STEP 9 — SNR Sweep: PSNR & SSIM vs Eb/N0
% =========================================================================
fprintf('--- Step 8: Quality vs SNR Sweep (AWGN only, fixed channel) ---\n');
fprintf('    (Uses AWGN only to isolate SNR effect — clean sweep reference)\n\n');

snr_sweep_dB = -2:2:16;
psnr_sweep_unc  = zeros(size(snr_sweep_dB));
psnr_sweep_cod  = zeros(size(snr_sweep_dB));
ssim_sweep_unc  = zeros(size(snr_sweep_dB));
ssim_sweep_cod  = zeros(size(snr_sweep_dB));
ber_sweep_unc   = zeros(size(snr_sweep_dB));
ber_sweep_cod   = zeros(size(snr_sweep_dB));

for i = 1:length(snr_sweep_dB)
    EbN0_dB  = snr_sweep_dB(i);

    % ── Uncoded: SNR_sample = Eb/N0 (1 bit/symbol BPSK) ─────────────
    rx_s_u  = awgn_channel(txSym_uncoded, EbN0_dB);
    rb_u    = bpsk_demodulate(rx_s_u);
    rim_u   = bits_to_image(rb_u, CROP_ROWS, CROP_COLS);
    ber_sweep_unc(i)  = calculate_ber(bits_orig, rb_u);
    [psnr_sweep_unc(i), ~] = calculate_psnr(orig_pixels, rim_u);
    [ssim_sweep_unc(i), ~] = calculate_ssim(orig_pixels, rim_u);

    % ── Coded: channel Ec/N0 = Eb/N0 + 10*log10(R) = Eb/N0 - 3 dB ──
    snr_coded_dB = EbN0_dB + 10*log10(fec_info.rate);
    rx_s_c  = awgn_channel(txSym_coded, snr_coded_dB);
    nv_c    = mean(abs(txSym_coded).^2) / 10^(snr_coded_dB/10);
    [llr_sw, ~] = bpsk_demodulate_soft(rx_s_c, nv_c);
    rb_c    = viterbi_decode(llr_sw, num_info_bits, 'soft');
    rim_c   = bits_to_image(rb_c, CROP_ROWS, CROP_COLS);
    ber_sweep_cod(i)  = calculate_ber(bits_orig, rb_c);
    [psnr_sweep_cod(i), ~] = calculate_psnr(orig_pixels, rim_c);
    [ssim_sweep_cod(i), ~] = calculate_ssim(orig_pixels, rim_c);

    fprintf('  Eb/N0=%+4.0f dB | BER_unc=%.1e  PSNR_unc=%5.1f dB  SSIM_unc=%.3f | BER_cod=%.1e  PSNR_cod=%5.1f dB  SSIM_cod=%.3f\n', ...
            EbN0_dB, ber_sweep_unc(i), psnr_sweep_unc(i), ssim_sweep_unc(i), ...
            ber_sweep_cod(i), psnr_sweep_cod(i), ssim_sweep_cod(i));
end

% =========================================================================
% VISUALIZATION — 3 figures
% =========================================================================

% ── Figure 1: Image Comparison (original | uncoded | coded) ─────────────
fig1 = figure('Name', 'Phase 11: Image Reconstruction Comparison', ...
              'Position', [30, 100, 1200, 420]);

subplot(1,4,1);
imshow(orig_pixels); title('Original', 'FontSize', 11);
xlabel(sprintf('%d×%d px', CROP_ROWS, CROP_COLS), 'FontSize', 9);

subplot(1,4,2);
imshow(recon_uncoded);
title(sprintf('Uncoded BPSK\nPSNR=%.1f dB  SSIM=%.3f', psnr_uncoded, ssim_uncoded), ...
      'FontSize', 10);
xlabel(sprintf('BER=%.1e  FER=%.1e', ber_uncoded, fer_uncoded), 'FontSize', 9);

subplot(1,4,3);
imshow(recon_coded);
title(sprintf('Coded + Soft Viterbi\nPSNR=%.1f dB  SSIM=%.3f', psnr_coded, ssim_coded), ...
      'FontSize', 10);
xlabel(sprintf('BER=%.1e  FER=%.1e', ber_coded, fer_coded), 'FontSize', 9);

% Error images (pixel-level absolute difference × 10 for visibility)
subplot(1,4,4);
err_u = abs(double(orig_pixels) - double(recon_uncoded));
err_c = abs(double(orig_pixels) - double(recon_coded));
imshow(uint8(min(err_u * 4, 255)));
title(sprintf('Pixel Error × 4\n(Uncoded vs Original)'), 'FontSize', 10);

sgtitle({'Phase 11: End-to-End Satellite Image Transmission', ...
         sprintf('5000 km | Rain=%.0f mm/hr | SNR=%.1f dB | Rate-1/2 K=7 FEC', ...
                 rain_rate_mmhr, m_u.SNR_dB)}, ...
        'FontSize', 11, 'FontWeight', 'bold');

% ── Figure 2: PSNR & SSIM vs Eb/N0 ─────────────────────────────────────
fig2 = figure('Name', 'Phase 11: Image Quality vs SNR', ...
              'Position', [30, 60, 1100, 500]);

subplot(1,2,1);
hold on; grid on;
plot(snr_sweep_dB, psnr_sweep_unc, 'rs-', 'LineWidth', 2, 'MarkerSize', 7, ...
     'DisplayName', 'Uncoded BPSK');
plot(snr_sweep_dB, psnr_sweep_cod, 'g^-', 'LineWidth', 2, 'MarkerSize', 7, ...
     'DisplayName', 'Coded + Soft Viterbi');
yline(40, 'k--', 'LineWidth', 1, 'DisplayName', 'PSNR=40 dB (excellent)');
xlabel('E_b/N_0 (dB)', 'FontSize', 12);
ylabel('PSNR (dB)', 'FontSize', 12);
title('Image Quality: PSNR vs E_b/N_0', 'FontSize', 11);
legend('Location', 'northwest', 'FontSize', 9);
xlim([snr_sweep_dB(1), snr_sweep_dB(end)]);

subplot(1,2,2);
hold on; grid on;
plot(snr_sweep_dB, ssim_sweep_unc, 'rs-', 'LineWidth', 2, 'MarkerSize', 7, ...
     'DisplayName', 'Uncoded BPSK');
plot(snr_sweep_dB, ssim_sweep_cod, 'g^-', 'LineWidth', 2, 'MarkerSize', 7, ...
     'DisplayName', 'Coded + Soft Viterbi');
yline(0.95, 'k--', 'LineWidth', 1, 'DisplayName', 'SSIM=0.95 (excellent)');
xlabel('E_b/N_0 (dB)', 'FontSize', 12);
ylabel('SSIM', 'FontSize', 12);
title('Image Quality: SSIM vs E_b/N_0', 'FontSize', 11);
legend('Location', 'northwest', 'FontSize', 9);
xlim([snr_sweep_dB(1), snr_sweep_dB(end)]);
ylim([-0.1, 1.1]);

sgtitle('Phase 11: Image Quality vs Channel SNR (AWGN sweep, 64×64 cameraman)', ...
        'FontSize', 11, 'FontWeight', 'bold');

% ── Figure 3: BER/FER bar chart + metric summary ─────────────────────────
fig3 = figure('Name', 'Phase 11: BER & FER Comparison', ...
              'Position', [30, 60, 900, 420]);

subplot(1,2,1);
hold on; grid on;
mask_u = ber_sweep_unc > 0;
mask_c = ber_sweep_cod > 0;
if any(mask_u)
    semilogy(snr_sweep_dB(mask_u), ber_sweep_unc(mask_u), 'rs-', ...
             'LineWidth', 2, 'MarkerSize', 7, 'DisplayName', 'Uncoded BPSK');
end
if any(mask_c)
    semilogy(snr_sweep_dB(mask_c), ber_sweep_cod(mask_c), 'g^-', ...
             'LineWidth', 2, 'MarkerSize', 7, 'DisplayName', 'Coded + Soft Viterbi');
end
xlabel('E_b/N_0 (dB)', 'FontSize', 12);
ylabel('BER', 'FontSize', 12);
title('BER vs E_b/N_0 (Image bits)', 'FontSize', 11);
legend('Location', 'southwest', 'FontSize', 9);
ylim([1e-5, 1]); set(gca, 'YScale', 'log');
xlim([snr_sweep_dB(1), snr_sweep_dB(end)]);

subplot(1,2,2);
% Clean text summary panel — avoids mixed-scale axis confusion
axis off;
title(sprintf('Metric Summary @ SNR=%.1f dB\n(Satellite channel scenario)', m_u.SNR_dB), ...
      'FontSize', 10, 'FontWeight', 'bold');

rows_txt = { ...
    'Metric',        'Uncoded BPSK',        'Coded + FEC',          'Change'; ...
    '─────────',     '──────────────',       '──────────────',        '──────────'; ...
    'BER',           sprintf('%.2e', ber_uncoded),   sprintf('%.2e', ber_coded),    sprintf('%.0fx better', max(ber_uncoded/max(ber_coded,1e-9),1)); ...
    'FER',           sprintf('%.2e', fer_uncoded),   sprintf('%.2e', fer_coded),    ''; ...
    'PSNR (dB)',     sprintf('%.1f', psnr_uncoded),  sprintf('%.1f', psnr_coded),   sprintf('+%.1f dB', psnr_coded-psnr_uncoded); ...
    'SSIM',          sprintf('%.4f', ssim_uncoded),  sprintf('%.4f', ssim_coded),   sprintf('+%.4f', ssim_coded-ssim_uncoded); ...
    'MSE',           sprintf('%.1f', mse_u),         sprintf('%.1f', mse_c),        '' };

col_x = [0.05, 0.30, 0.57, 0.80];
row_y = linspace(0.85, 0.10, size(rows_txt,1));

for r = 1:size(rows_txt,1)
    for c = 1:size(rows_txt,2)
        if r == 1
            fw = 'bold'; fs = 9;
        else
            fw = 'normal'; fs = 9;
        end
        text(col_x(c), row_y(r), rows_txt{r,c}, ...
             'Units', 'normalized', 'FontSize', fs, 'FontWeight', fw, ...
             'FontName', 'FixedWidth');
    end
end

sgtitle('Phase 11: BER/FER & Quality Metrics — Coded vs Uncoded', ...
        'FontSize', 11, 'FontWeight', 'bold');

% =========================================================================
% FINAL REPORT
% =========================================================================
fprintf('\n============================================================\n');
fprintf(' Phase 11 Complete — Final Report\n');
fprintf('============================================================\n');
fprintf(' Image          : cameraman.tif, %dx%d crop, %d bits\n', ...
        CROP_ROWS, CROP_COLS, num_info_bits);
fprintf(' Channel        : %g km | %.0f mm/hr rain | %.0f m/s | K=%d dB\n', ...
        distance_m/1e3, rain_rate_mmhr, v_rel_mps, K_dB);
fprintf(' Channel SNR    : %.2f dB\n', m_u.SNR_dB);
fprintf('------------------------------------------------------------\n');
fprintf(' Metric         Uncoded BPSK    Coded + FEC     Improvement\n');
fprintf('------------------------------------------------------------\n');

psnr_gain = psnr_coded - psnr_uncoded;
ssim_gain = ssim_coded - ssim_uncoded;
ber_ratio = ber_uncoded / max(ber_coded, 1e-9);

fprintf(' BER            %-14.2e  %-14.2e  %.1fx lower\n', ...
        ber_uncoded, ber_coded, ber_ratio);
fprintf(' FER            %-14.2e  %-14.2e\n', fer_uncoded, fer_coded);
fprintf(' PSNR (dB)      %-14.1f  %-14.1f  +%.1f dB\n', ...
        psnr_uncoded, psnr_coded, psnr_gain);
fprintf(' SSIM           %-14.4f  %-14.4f  +%.4f\n', ...
        ssim_uncoded, ssim_coded, ssim_gain);
fprintf('------------------------------------------------------------\n');
fprintf(' FEC round-trip sanity: %d errors (should be 0)\n', rt_errors);
fprintf('============================================================\n\n');
fprintf('Figures generated:\n');
fprintf('  Fig 1: Image reconstruction comparison (original / uncoded / coded)\n');
fprintf('  Fig 2: PSNR & SSIM vs Eb/N0 sweep\n');
fprintf('  Fig 3: BER vs Eb/N0 + metric bar chart\n');
