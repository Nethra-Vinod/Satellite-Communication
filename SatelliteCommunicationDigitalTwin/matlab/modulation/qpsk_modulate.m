% qpsk_modulate.m
% SatLink-DT — Phase 2: QPSK modulation with Gray coding.
%
% Maps pairs of bits to one of four QPSK symbols on the unit circle.
% Gray coding: 00→NE, 01→NW, 11→SW, 10→SE  (standard DVB/CCSDS mapping)
%
% Usage:
%   symbols = qpsk_modulate(bits)
%
% Input:
%   bits    — column vector of bits (0/1). Length must be even.
%
% Output:
%   symbols — complex column vector of length N/2.
%             Each symbol has magnitude 1/sqrt(2) per axis → unit energy.
%
% Symbol mapping (Gray-coded):
%   Dibit  Phase     Symbol (I + jQ)
%   00     45°       +1/√2 + j·1/√2
%   01    135°       -1/√2 + j·1/√2
%   11    225°       -1/√2 - j·1/√2
%   10    315°       +1/√2 - j·1/√2

function symbols = qpsk_modulate(bits)
    bits = bits(:);   % ensure column vector
    N = length(bits);
    if mod(N, 2) ~= 0
        error('qpsk_modulate: bit vector length must be even (got %d).', N);
    end

    % Reshape into Nsym × 2 dibits  [b0, b1]
    dibits = reshape(bits, 2, N/2).';   % Nsym × 2

    b0 = dibits(:,1);   % first bit of pair  → I axis
    b1 = dibits(:,2);   % second bit of pair → Q axis

    % Gray-coded BPSK on each axis: 0 → +1/√2,  1 → -1/√2
    A = 1/sqrt(2);
    I = A * (1 - 2*b0);   % b0=0 → +A, b0=1 → -A
    Q = A * (1 - 2*b1);   % b1=0 → +A, b1=1 → -A

    symbols = I + 1i*Q;
end
