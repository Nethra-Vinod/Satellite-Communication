% rician_channel.m
% SatLink-DT — Phase 4: Rician flat-fading channel.
%
% Models LOS-dominant satellite fading with configurable K-factor.
%
% Usage:
%   fadedSignal        = rician_channel(signal, K_dB)
%   [fadedSignal, h]   = rician_channel(signal, K_dB)
%
% Inputs:
%   signal  — transmitted baseband signal (real or complex column vector)
%   K_dB    — Rician K-factor in dB (0 dB → Rayleigh, >>0 dB → near-AWGN)
%
% Outputs:
%   fadedSignal — channel output: h .* signal
%   h           — (optional) complex channel coefficient vector (N×1)
%
% Physics:
%   K = 10^(K_dB/10)  (linear)
%   h = sqrt(K/(K+1))           ← deterministic LOS component
%     + sqrt(1/(2(K+1))) * (n_I + j*n_Q)   ← scattered component
%   where n_I, n_Q ~ N(0,1)

function [fadedSignal, h] = rician_channel(signal, K_dB)
    signal = signal(:);          % enforce column vector
    K = 10^(K_dB / 10);         % linear K-factor
    N = length(signal);

    % LOS (deterministic) + scattered (stochastic) components
    los     = sqrt(K / (K + 1));
    scatter = sqrt(1 / (2*(K + 1))) * (randn(N, 1) + 1i*randn(N, 1));
    h       = los + scatter;

    fadedSignal = h .* signal;
end
