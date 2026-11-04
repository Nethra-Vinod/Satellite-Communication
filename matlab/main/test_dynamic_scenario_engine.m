% test_dynamic_scenario_engine.m
% SatLink-DT — Phase 13 Test & Validation: Dynamic Scenario Engine
%
% PURPOSE:
%   Executes dynamic time-series scenarios of a satellite link:
%     - Varying distance (Orbital Pass)
%     - Varying atmospheric rain rate (Rain Front / Storm)
%     - Varying Doppler frequency shift
%     - Varying link SNR
%   Evaluates AMC mode switching at 5 dB and 11 dB thresholds.
%   Compares dynamic AMC against Fixed Mode 1 (BPSK+FEC) and Fixed Mode 3 (QPSK).
%   Exports JSON & MAT datasets for Web Dashboard / Digital Twin integration.

clc; clear; close all;
addpath(genpath(fileparts(fileparts(mfilename('fullpath')))));
p = system_params();

fprintf('====================================================================\n');
fprintf(' Phase 13: Dynamic Scenario Engine Validation & Data Export\n');
fprintf('====================================================================\n\n');

% Set stress power for BER-visible region
p.tx_power_W = 0.5;

% Load test image for real image reconstruction quality tracking
img_struct  = load_test_image();
orig_pixels = img_struct.pixels(1:64, 1:64);

% ── Scenario Definition ───────────────────────────────────────────────────
N_steps  = 25;
time_vec = linspace(0, 300, N_steps); % 5-minute orbital pass simulation

% 1. Satellite Distance Curve (LEO Overhead Pass: 800 km -> 500 km zenith -> 2500 km)
dist_km  = 500 + 1500 * (1 - cos(linspace(0, 2*pi, N_steps))) / 2;

% 2. Rain Rate Profile (Clear sky -> Heavy rainstorm -> Light rain)
% Rain rate peaks around step 15 (up to 30 mm/hr)
rain_mmhr = 2 + 28 * exp(-((time_vec - 180)/60).^2);

% 3. Relative Velocity & Doppler Profile (+7500 m/s to -7500 m/s)
v_rel_mps = 7500 * cos(linspace(0, pi, N_steps));

% Build Scenario Config
scen_cfg.time_vec     = time_vec;
scen_cfg.dist_km      = dist_km;
scen_cfg.rain_mmhr    = rain_mmhr;
scen_cfg.v_rel_mps    = v_rel_mps;
scen_cfg.eff_path_km  = 5;
scen_cfg.K_dB         = 10;
scen_cfg.fs_Hz        = 10e6;
scen_cfg.image_pixels = orig_pixels;

% ── Execute Dynamic Scenario Engine ───────────────────────────────────────
results = dynamic_scenario_engine(scen_cfg, p);

% ── AMC Threshold Verification ─────────────────────────────────────────────
fprintf('\n--- AMC Threshold Verification (5.0 dB & 11.0 dB) ---\n');
fprintf('%-6s  %-10s  %-10s  %-12s  %-10s  %-12s\n', ...
        'Step', 'Time (s)', 'SNR (dB)', 'Selected Mode', 'Expected', 'Status');
fprintf('%s\n', repmat('-', 1, 68));

passed_amc_checks = 0;
for i = 1:N_steps
    snr = results.SNR_dB(i);
    mode = results.mode_amc(i);
    
    if snr < 5.0
        exp_mode = 1;
    elseif snr < 11.0
        exp_mode = 2;
    else
        exp_mode = 3;
    end
    
    if mode == exp_mode
        status_str = 'PASS ✓';
        passed_amc_checks = passed_amc_checks + 1;
    else
        status_str = 'FAIL ✗';
    end
    
    fprintf('%-6d  %-10.1f  %-10.2f  Mode %d       Mode %d       %s\n', ...
            i, time_vec(i), snr, mode, exp_mode, status_str);
end

fprintf('AMC Threshold Assertions Passed: %d / %d\n', passed_amc_checks, N_steps);
if passed_amc_checks == N_steps
    fprintf('✓ ALL AMC SWITCHING THRESHOLDS VALIDATED SUCCESSFULLY AT 5 dB & 11 dB!\n\n');
else
    warning('Some AMC thresholds did not match expectations!');
end

% ── Export Results to JSON & MAT for Web Dashboard ────────────────────────
results_dir = fullfile(fileparts(mfilename('fullpath')), '..', 'results');
if ~exist(results_dir, 'dir')
    mkdir(results_dir);
end

mat_file  = fullfile(results_dir, 'dynamic_scenario_results.mat');
json_file = fullfile(results_dir, 'dynamic_scenario_results.json');

save(mat_file, 'results', 'scen_cfg');
fprintf('Saved MAT results to: %s\n', mat_file);

% Convert struct to JSON text
json_data.time           = results.time;
json_data.dist_km        = results.dist_km;
json_data.rain_mmhr      = results.rain_mmhr;
json_data.v_rel_mps      = results.v_rel_mps;
json_data.SNR_dB         = results.SNR_dB;
json_data.Prx_dBW        = results.Prx_dBW;
json_data.fspl_dB        = results.fspl_dB;
json_data.atten_dB       = results.atten_dB;
json_data.fd_Hz          = results.fd_Hz;
json_data.mode_amc       = results.mode_amc;
json_data.eff_amc        = results.eff_amc;
json_data.ber_amc        = results.ber_amc;
json_data.fer_amc        = results.fer_amc;
json_data.thru_amc_Mbps  = results.thru_amc_Mbps;
json_data.ber_fixed1     = results.ber_fixed1;
json_data.fer_fixed1     = results.fer_fixed1;
json_data.thru_fixed1_Mbps = results.thru_fixed1_Mbps;
json_data.ber_fixed3     = results.ber_fixed3;
json_data.fer_fixed3     = results.fer_fixed3;
json_data.thru_fixed3_Mbps = results.thru_fixed3_Mbps;
json_data.psnr_amc       = results.psnr_amc;
json_data.ssim_amc       = results.ssim_amc;

fid = fopen(json_file, 'w');
if fid ~= -1
    fwrite(fid, jsonencode(json_data), 'char');
    fclose(fid);
    fprintf('Saved JSON telemetry dataset to: %s\n\n', json_file);
end

% Also write to dataset folder
dataset_dir = fullfile(fileparts(mfilename('fullpath')), '..', '..', 'dataset');
if exist(dataset_dir, 'dir')
    ds_json = fullfile(dataset_dir, 'dynamic_scenario_results.json');
    fid2 = fopen(ds_json, 'w');
    if fid2 ~= -1
        fwrite(fid2, jsonencode(json_data), 'char');
        fclose(fid2);
    end
end

% ── Visualization ─────────────────────────────────────────────────────────
fig = figure('Name', 'Phase 13: Dynamic Scenario Engine & AMC Performance', ...
             'Position', [50, 50, 1300, 750], 'Visible', 'off');

% Subplot 1: Link Environment (Distance, Rain, Doppler)
subplot(2,2,1);
yyaxis left;
plot(time_vec, dist_km, 'b-o', 'LineWidth', 2, 'DisplayName', 'Distance (km)');
ylabel('Distance (km)', 'Color', 'b');
hold on;
plot(time_vec, rain_mmhr*20, 'c--', 'LineWidth', 1.5, 'DisplayName', 'Rain (mm/hr × 20)');

yyaxis right;
plot(time_vec, results.fd_Hz/1e3, 'm-s', 'LineWidth', 1.5, 'DisplayName', 'Doppler (kHz)');
ylabel('Doppler (kHz)', 'Color', 'm');
xlabel('Time (s)');
title('Scenario Timeline: Trajectory & Weather');
grid on; legend('Location', 'northwest');

% Subplot 2: SNR & AMC Mode Transitions
subplot(2,2,2);
yyaxis left;
plot(time_vec, results.SNR_dB, 'b-o', 'LineWidth', 2, 'DisplayName', 'Channel SNR');
yline(11.0, 'k--', 'Mode 3 Threshold (11 dB)');
yline(5.0, 'k:', 'Mode 2 Threshold (5 dB)');
ylabel('SNR (dB)', 'Color', 'b');
ylim([-5, 25]);

yyaxis right;
stairs(time_vec, results.mode_amc, 'r-', 'LineWidth', 2.5, 'DisplayName', 'AMC Mode');
ylabel('AMC Mode Index', 'Color', 'r');
ylim([0.5, 3.5]);
yticks([1 2 3]);
yticklabels({'1: BPSK+FEC', '2: QPSK+FEC', '3: QPSK Uncoded'});
xlabel('Time (s)');
title('SNR & Adaptive AMC Mode Selection');
grid on;

% Subplot 3: BER Comparison (Log Scale)
subplot(2,2,3);
semilogy(time_vec, max(results.ber_fixed3, 1e-5), 'r--s', 'LineWidth', 1.5, 'DisplayName', 'Fixed QPSK (No FEC)');
hold on;
semilogy(time_vec, max(results.ber_amc, 1e-5), 'g-o', 'LineWidth', 2.5, 'DisplayName', 'Dynamic AMC');
semilogy(time_vec, max(results.ber_fixed1, 1e-5), 'b-^', 'LineWidth', 1.5, 'DisplayName', 'Fixed BPSK + FEC');
yline(1e-4, 'k--', 'Target BER = 1e-4');
xlabel('Time (s)'); ylabel('Bit Error Rate (BER)');
title('Reliability (BER) Comparison');
legend('Location', 'northeast');
ylim([1e-5, 1]); grid on;

% Subplot 4: Throughput Comparison (Mbps)
subplot(2,2,4);
plot(time_vec, results.thru_fixed3_Mbps, 'r--s', 'LineWidth', 1.5, 'DisplayName', 'Fixed QPSK (20 Mbps)');
hold on;
plot(time_vec, results.thru_amc_Mbps, 'g-o', 'LineWidth', 2.5, 'DisplayName', 'Dynamic AMC');
plot(time_vec, results.thru_fixed1_Mbps, 'b-^', 'LineWidth', 1.5, 'DisplayName', 'Fixed BPSK+FEC (5 Mbps)');
xlabel('Time (s)'); ylabel('Throughput (Mbps)');
title('Spectral Throughput Comparison');
legend('Location', 'northwest');
ylim([0, 25]); grid on;

sgtitle('Phase 13: Dynamic Scenario Engine Validation', 'FontSize', 12, 'FontWeight', 'bold');

fig_png = fullfile(results_dir, 'Phase13_Dynamic_Scenario_Performance.png');
saveas(fig, fig_png);
fprintf('Saved visualization figure to: %s\n', fig_png);

fprintf('\n=== Phase 13 Validation Complete ===\n');
