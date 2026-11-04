% test_link_budget.m
% SatLink-DT — Phase 7 Unit Test: Satellite Path Loss & Link Budget
%
% Validates FSPL and SNR calculations over distance ranges, simulating
% satellite link degradation based on pure physical parameters.
clc; clear; close all;
addpath(genpath(fileparts(fileparts(mfilename('fullpath')))));
p = system_params();

fprintf('=== Phase 7 Unit Test: Link Budget & FSPL ===\n\n');

% Bandwidth assumed as 1 MHz (matches 1 Msps symbol rate)
bw_Hz = 1e6; 

% ── Single Point Validations (LEO & GEO Zenith) ────────────────
d_leo = p.leo_alt_km * 1000;
d_geo = p.geo_alt_km * 1000;

[Prx_leo, SNR_leo, fspl_leo] = satellite_link_budget(d_leo, bw_Hz, p);
[Prx_geo, SNR_geo, fspl_geo] = satellite_link_budget(d_geo, bw_Hz, p);

fprintf('--- Link Parameters ---\n');
fprintf('Carrier Freq : %.1f GHz\n', p.freq_Hz / 1e9);
fprintf('Bandwidth    : %.1f MHz\n', bw_Hz / 1e6);
fprintf('Tx Power     : %.1f W (%.1f dBW)\n', p.tx_power_W, 10*log10(p.tx_power_W));
fprintf('Tx Gain      : %.1f dBi\n', p.tx_gain_dBi);
fprintf('Rx Gain      : %.1f dBi\n', p.rx_gain_dBi);
fprintf('System Temp  : %.1f K\n\n', p.T_sys_K);

fprintf('--- LEO Zenith Validation (%.1f km) ---\n', d_leo / 1000);
fprintf('FSPL         : %.2f dB\n', fspl_leo);
fprintf('Rx Power     : %.2f dBW\n', Prx_leo);
fprintf('SNR          : %.2f dB\n\n', SNR_leo);

fprintf('--- GEO Zenith Validation (%.1f km) ---\n', d_geo / 1000);
fprintf('FSPL         : %.2f dB\n', fspl_geo);
fprintf('Rx Power     : %.2f dBW\n', Prx_geo);
fprintf('SNR          : %.2f dB\n\n', SNR_geo);

% ── Sweep Distance for Plotting ────────────────────────────────
dist_km = linspace(500, 40000, 1000); % Sweep from LEO to GEO range
dist_m = dist_km * 1000;

fspl_sweep = zeros(size(dist_m));
snr_sweep  = zeros(size(dist_m));

for i = 1:length(dist_m)
    [~, snr_sweep(i), fspl_sweep(i)] = satellite_link_budget(dist_m(i), bw_Hz, p);
end

% ── Visualization ──────────────────────────────────────────────
figure('Name', 'Physics-Based Link Budget', 'Position', [150, 150, 1000, 400]);

% FSPL vs Distance
subplot(1,2,1);
plot(dist_km, fspl_sweep, 'b-', 'LineWidth', 2);
xline(p.leo_alt_km, 'k--', 'LEO', 'LabelHorizontalAlignment','left');
xline(p.geo_alt_km, 'k--', 'GEO', 'LabelHorizontalAlignment','right');
grid on;
xlabel('Distance (km)');
ylabel('Free Space Path Loss (dB)');
title(sprintf('FSPL vs Distance (%.1f GHz)', p.freq_Hz / 1e9));

% SNR vs Distance
subplot(1,2,2);
plot(dist_km, snr_sweep, 'r-', 'LineWidth', 2);
hold on;
xline(p.leo_alt_km, 'k--', 'LEO');
xline(p.geo_alt_km, 'k--', 'GEO');
yline(0, 'k:', '0 dB Threshold'); % Communication effectively lost here without heavy coding
grid on;
xlabel('Distance (km)');
ylabel('Receiver SNR (dB)');
title(sprintf('SNR vs Distance (%.1f MHz BW)', bw_Hz / 1e6));

fprintf('=== Visualization Generated ===\n');
