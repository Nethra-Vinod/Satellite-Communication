% qpsk_demodulate.m
% SatLink-DT — Phase 2: QPSK hard-decision demodulation.
%
% Recovers bit pairs from received complex QPSK symbols using
% the same Gray coding as qpsk_modulate.m.  Operates on the sign
% of the real (I) and imaginary (Q) components — no knowledge of
% channel state required.
%
% Usage:
%   bits = qpsk_demodulate(symbols)
%
% Input:
%   symbols — complex column vector of received QPSK symbols
%
% Output:
%   bits    — column vector of decoded bits (0/1), length = 2 * Nsym

function bits = qpsk_demodulate(symbols)
    symbols = symbols(:);          % ensure column vector
    Nsym = length(symbols);

    % Recover I and Q bits via sign decision
    % +real → b0=0,  -real → b0=1
    % +imag → b1=0,  -imag → b1=1
    b0 = double(real(symbols) < 0);    % Nsym × 1
    b1 = double(imag(symbols) < 0);    % Nsym × 1

    % Interleave: [b0(1), b1(1), b0(2), b1(2), ...]
    bits = zeros(2*Nsym, 1);
    bits(1:2:end) = b0;
    bits(2:2:end) = b1;
end
