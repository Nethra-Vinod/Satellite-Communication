% zf_equalizer.m
% SatLink-DT — Phase 5: Zero-Forcing (ZF) channel equalizer.
%
% Inverts the channel: equalizedSignal = receivedSignal ./ h
% Requires perfect channel state information (CSI).
%
% WARNING: ZF amplifies noise when |h| is small (near-zero).
%          Use mmse_equalizer.m when noise is significant.
%
% Usage:
%   equalizedSignal = zf_equalizer(receivedSignal, h)
%   equalizedSignal = zf_equalizer(receivedSignal, h, threshold)
%
% Inputs:
%   receivedSignal — received (faded + noisy) signal vector
%   h              — complex channel coefficient vector (same size)
%   threshold      — (optional) minimum |h| before clamping (default: 1e-3)
%                    Prevents division by near-zero coefficients.
%
% Output:
%   equalizedSignal — channel-inverted signal vector

function equalizedSignal = zf_equalizer(receivedSignal, h, threshold)
    if nargin < 3
        threshold = 1e-3;   % guard against |h| → 0 (worst-case K=0, Rayleigh)
    end

    h = h(:);
    receivedSignal = receivedSignal(:);

    % Clamp |h| to avoid numerical explosion
    h_abs = abs(h);
    h_safe = h;
    h_safe(h_abs < threshold) = threshold * exp(1i * angle(h(h_abs < threshold)));

    equalizedSignal = receivedSignal ./ h_safe;
end
