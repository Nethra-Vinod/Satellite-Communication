% doppler_compensator.m
% SatLink-DT — Phase 6: Doppler Compensation (DSP).
%
% Applies the inverse phase rotation to correct for the estimated
% Doppler frequency shift.
%
% Usage:
%   comp_signal = doppler_compensator(signal, fd_est_Hz, fs_Hz)
%
% Inputs:
%   signal    — received baseband signal (complex column vector)
%   fd_est_Hz — Estimated Doppler shift in Hz (scalar or vector)
%   fs_Hz     — Sample (or symbol) rate in Hz
%
% Output:
%   comp_signal — Doppler-corrected baseband signal

function comp_signal = doppler_compensator(signal, fd_est_Hz, fs_Hz)
    signal = signal(:);
    N = length(signal);
    
    if isscalar(fd_est_Hz)
        fd_est_Hz = fd_est_Hz * ones(N, 1);
    else
        fd_est_Hz = fd_est_Hz(:);
    end
    
    % Inverse phase accumulation
    phase_correction = cumsum(-2 * pi * fd_est_Hz / fs_Hz);
    
    % Apply inverse rotation
    comp_signal = signal .* exp(1i * phase_correction);
end
