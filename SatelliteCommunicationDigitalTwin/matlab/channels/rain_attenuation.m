% rain_attenuation.m
% SatLink-DT — Phase 8: Rain Attenuation Model
%
% Computes physics-based rain attenuation based on the ITU-R P.838 specific 
% attenuation model (gamma = k * R^alpha). 
%
% Physics:
%   gamma_R (dB/km) = k * R^alpha
%   Total Attenuation (dB) = gamma_R * L_eff
%
% Usage:
%   atten_dB = rain_attenuation(rain_rate_mmhr, freq_Hz, eff_path_length_km)
%
% Inputs:
%   rain_rate_mmhr     — Rainfall rate in mm/h
%   freq_Hz            — Carrier frequency in Hz (calibrated for Ku-band ~12 GHz)
%   eff_path_length_km — Effective path length through the rain cell in km
%                        (depends on elevation angle and rain height, typ 3-6 km)
%
% Output:
%   atten_dB           — Total rain attenuation in dB

function atten_dB = rain_attenuation(rain_rate_mmhr, freq_Hz, eff_path_length_km)
    freq_GHz = freq_Hz / 1e9;
    
    % Interpolated coefficients for specific attenuation (ITU-R P.838)
    % Tuned specifically for standard 12 GHz Ku-band (Horizontal polarization)
    if freq_GHz >= 10 && freq_GHz <= 15
        k = 0.0188; 
        alpha = 1.217;
    elseif freq_GHz > 15 && freq_GHz <= 30
        % Approximate fallback for Ka-band ~20 GHz if used later
        k = 0.0751; 
        alpha = 1.099;
    else
        % General rough generic approximation for other bands
        k = 0.0188 * (freq_GHz / 12)^2;
        alpha = 1.2;
    end
    
    % Specific attenuation (dB/km)
    gamma_R = k .* (rain_rate_mmhr .^ alpha);
    
    % Total attenuation along the effective path (dB)
    atten_dB = gamma_R .* eff_path_length_km;
end
