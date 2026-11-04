% doppler_channel.m
% SatLink-DT — Phase 6: Doppler Shift Channel Model.
%
% Applies a constant or linearly time-varying phase rotation to the 
% baseband signal to simulate the Doppler frequency shift caused by 
% satellite relative motion.
%
% Physics:
%   f_d = (v_rel / c) * f_c
%   Phase rotation = exp(j * 2 * pi * f_d * t)
%
% Usage:
%   [shifted_signal, t] = doppler_channel(signal, fd_Hz, fs_Hz)
%
% Inputs:
%   signal  — baseband signal (real or complex column vector)
%   fd_Hz   — Doppler frequency shift in Hz (scalar or vector matching signal length)
%   fs_Hz   — Sample (or symbol) rate in Hz
%
% Outputs:
%   shifted_signal — signal with Doppler phase rotation applied
%   t              — time vector corresponding to the samples

function [shifted_signal, t] = doppler_channel(signal, fd_Hz, fs_Hz)
    signal = signal(:); % enforce column vector
    N = length(signal);
    
    % Time vector based on sample rate
    t = (0:N-1)' / fs_Hz;
    
    % Expand scalar fd to vector if necessary
    if isscalar(fd_Hz)
        fd_Hz = fd_Hz * ones(N, 1);
    else
        fd_Hz = fd_Hz(:);
        if length(fd_Hz) ~= N
            error('fd_Hz vector must match signal length.');
        end
    end
    
    % Accumulate phase (integral of frequency over time)
    % For constant fd, phase = 2*pi*fd*t
    % For varying fd, we use cumulative sum: phase = cumsum(2*pi*fd/fs)
    phase = cumsum(2 * pi * fd_Hz / fs_Hz);
    
    % Apply phase rotation
    phase_rotation = exp(1i * phase);
    shifted_signal = signal .* phase_rotation;
end
