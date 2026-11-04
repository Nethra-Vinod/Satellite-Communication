% free_space_path_loss.m
% SatLink-DT — Phase 7: Free-Space Path Loss (FSPL)
%
% Calculates the physics-based Free-Space Path Loss (FSPL) in decibels (dB)
% based on the Friis transmission equation formulation.
%
% Physics:
%   FSPL = (4 * pi * d * f / c)^2  (linear scale)
%   FSPL_dB = 20*log10(d) + 20*log10(f) + 20*log10(4*pi/c)
%
% Usage:
%   fspl_dB = free_space_path_loss(distance_m, freq_Hz, c_mps)
%
% Inputs:
%   distance_m — Distance between transmitter and receiver in meters
%   freq_Hz    — Carrier frequency in Hz
%   c_mps      — (Optional) Speed of light in m/s (default: 299792458)
%
% Output:
%   fspl_dB    — Free-Space Path Loss in dB

function fspl_dB = free_space_path_loss(distance_m, freq_Hz, c_mps)
    if nargin < 3
        c_mps = 299792458; % Exact speed of light
    end
    
    % Enforce positive distance to avoid log10(0)
    distance_m = max(distance_m, 1);
    
    fspl_dB = 20 * log10(distance_m) + 20 * log10(freq_Hz) + 20 * log10(4 * pi / c_mps);
end
