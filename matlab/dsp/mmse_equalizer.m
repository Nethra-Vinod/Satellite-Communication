% mmse_equalizer.m
% SatLink-DT — Phase 5: Minimum Mean Square Error (MMSE) equalizer.
%
% MMSE equalizer trades off channel inversion against noise amplification.
% Unlike ZF, it remains stable when |h| is small because it regularizes
% with the noise variance.
%
% Formula:
%   W_MMSE = conj(h) / (|h|² + σ²/σ_s²)
%
% where:
%   h      — complex channel coefficient (scalar or vector)
%   σ²     — noise variance (= signalPower / SNR_linear)
%   σ_s²   — signal (symbol) power (= 1 for unit-power constellations)
%
% Usage:
%   equalizedSignal = mmse_equalizer(receivedSignal, h, noise_var)
%   equalizedSignal = mmse_equalizer(receivedSignal, h, noise_var, signal_var)
%
% Inputs:
%   receivedSignal — received (faded + noisy) signal vector
%   h              — complex channel coefficient vector (same size)
%   noise_var      — noise variance σ² (scalar, positive)
%   signal_var     — (optional) symbol power σ_s² (default: 1.0)
%
% Output:
%   equalizedSignal — MMSE-equalized signal vector

function equalizedSignal = mmse_equalizer(receivedSignal, h, noise_var, signal_var)
    if nargin < 4 || isempty(signal_var)
        signal_var = 1.0;   % unit-power constellation assumption
    end

    h = h(:);
    receivedSignal = receivedSignal(:);

    % MMSE weight (per-symbol Wiener filter)
    W = conj(h) ./ (abs(h).^2 + noise_var / signal_var);

    equalizedSignal = W .* receivedSignal;
end
