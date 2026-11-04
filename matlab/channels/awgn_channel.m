% awgn_channel.m
% SatLink-DT — Phase 3: Additive White Gaussian Noise channel.
%
% Supports both real (BPSK) and complex (QPSK, QAM) baseband signals.
%
% Usage:
%   received = awgn_channel(signal, snr_dB)
%   received = awgn_channel(signal, snr_dB, isComplex)
%
% Inputs:
%   signal    — transmitted signal vector (real or complex)
%   snr_dB    — signal-to-noise ratio in dB (per sample, not Eb/N0)
%   isComplex — (optional, logical) true → add complex AWGN (default: false
%               for real signals, true for complex signals automatically)
%
% Output:
%   received  — signal + noise vector, same size as signal

function received = awgn_channel(signal, snr_dB, isComplex)
    % Auto-detect complex signal if flag not provided
    if nargin < 3
        isComplex = ~isreal(signal);
    end

    snr_linear  = 10^(snr_dB / 10);
    signalPower = mean(abs(signal).^2);
    noisePower  = signalPower / snr_linear;

    if isComplex
        % Complex AWGN: equal power on I and Q branches
        noise = sqrt(noisePower / 2) * (randn(size(signal)) + ...
                                        1i * randn(size(signal)));
    else
        % Real AWGN: correct for BPSK real-baseband
        noise = sqrt(noisePower) * randn(size(signal));
    end

    received = signal + noise;
end