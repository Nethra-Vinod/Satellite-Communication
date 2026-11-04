% test_rain_attenuation.m
% SatLink-DT — Phase 8 Unit Test: Rain Attenuation
%
% Validates the rain attenuation model by applying it to the LEO satellite
% link budget. Shows how varying rain rates degrade the received SNR.
clc; clear; close all;
addpath(genpath(fileparts(fileparts(mfilename('fullpath')))));
p = system_params();

fprintf('=== Phase 8 Unit Test: Rain Attenuation ===\n\n');

% ── Setup Physics Parameters ──────────────────────────────────
bw_Hz = 1e6;                 % 1 MHz bandwidth
d_leo = p.leo_alt_km * 1000; % LEO distance in meters

% Get the clear-sky baseline SNR using the Phase 7 link budget module
[Prx_clear, SNR_clear, ~] = satellite_link_budget(d_leo, bw_Hz, p);

fprintf('--- Clear Sky Baseline (LEO Zenith) ---\n');
fprintf('Carrier Freq : %.1f GHz\n', p.freq_Hz / 1e9);
fprintf('Clear SNR    : %.2f dB\n\n', SNR_clear);

% ── Rain Modeling Analysis ────────────────────────────────────
% Effective path length through the rain layer. 
% For a zenith pass (90 deg elevation) and rain height of ~5 km.
eff_path_km = 5.0; 

rain_rates = [1, 5, 10, 25, 50, 100]; % mm/hr
conditions = {'Light', 'Moderate', 'Heavy', 'Very Heavy', 'Extreme', 'Monsoon'};

fprintf('--- Rain Impact Analysis (Effective Path = %.1f km) ---\n', eff_path_km);
for i = 1:length(rain_rates)
    R = rain_rates(i);
    atten_dB = rain_attenuation(R, p.freq_Hz, eff_path_km);
    
    % The actual received SNR drops exactly by the attenuation amount
    snr_rain = SNR_clear - atten_dB;
    
    fprintf('%-11s (%3d mm/hr): Attenuation = %5.2f dB | Resulting SNR = %5.2f dB\n', ...
            conditions{i}, R, atten_dB, snr_rain);
end
fprintf('\n');

% ── Visualization ──────────────────────────────────────────────
R_sweep = linspace(0, 150, 200); % Continuous rain rate sweep
atten_sweep = rain_attenuation(R_sweep, p.freq_Hz, eff_path_km);
snr_sweep = SNR_clear - atten_sweep;

figure('Name', 'Physics-Based Rain Attenuation', 'Position', [150, 150, 1000, 400]);

% Rain Rate vs Attenuation
subplot(1,2,1);
plot(R_sweep, atten_sweep, 'b-', 'LineWidth', 2);
grid on;
xlabel('Rain Rate (mm/hr)');
ylabel('Total Attenuation (dB)');
title(sprintf('Rain Attenuation vs Rate (%.1f GHz, %.1f km Path)', p.freq_Hz/1e9, eff_path_km));

% Rain Rate vs Resulting SNR
subplot(1,2,2);
plot(R_sweep, snr_sweep, 'r-', 'LineWidth', 2);
hold on;
yline(0, 'k:', '0 dB Threshold', 'LabelHorizontalAlignment', 'left', 'LineWidth', 1.5);
grid on;
xlabel('Rain Rate (mm/hr)');
ylabel('Receiver SNR (dB)');
title('Receiver SNR vs Rain Rate (LEO Link)');

fprintf('=== Visualization Generated ===\n');
