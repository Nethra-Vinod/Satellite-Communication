% conv_encode.m
% SatLink-DT — Phase 10: Convolutional Encoder (Rate 1/2, K=7)
%
% Implements the industry-standard rate-1/2, constraint-length-7
% convolutional code used in NASA deep-space and CCSDS satellite links.
%
% Generator polynomials (octal):  g1 = 171 (octal) = 1111001 (binary)
%                                  g2 = 133 (octal) = 1011011 (binary)
%
% The encoder uses a 6-bit shift register (memory M = K-1 = 6).
% For each input bit, two output bits (parity bits c1, c2) are produced,
% making this a rate R = 1/2 code.
%
% Termination: The encoder is zero-terminated (tail-biting with 6 zero
% bits appended to flush the shift register to the all-zero state).
% This ensures the Viterbi decoder can start and end at state 0.
%
% Usage:
%   [encoded_bits, info] = conv_encode(bits)
%
% Inputs:
%   bits        — column vector of information bits (0/1), length N
%
% Outputs:
%   encoded_bits — column vector of encoded bits (0/1), length 2*(N+6)
%   info         — struct with encoder metadata:
%                   .rate           = 1/2
%                   .constraint_len = 7
%                   .memory         = 6
%                   .g1_octal       = 171
%                   .g2_octal       = 133
%                   .num_info_bits  = N
%                   .num_tail_bits  = 6
%                   .num_enc_bits   = 2*(N+6)
%
% References:
%   Proakis & Salehi, "Digital Communications", 5th ed., Ch. 8
%   CCSDS 131.0-B-3 Telemetry Channel Coding Standard

function [encoded_bits, info] = conv_encode(bits)

    bits = bits(:);           % enforce column vector
    N    = length(bits);

    % ── Generator polynomials (rate 1/2, K=7, NASA/CCSDS standard) ──
    % Octal 171 = binary 1111001  →  taps at positions [1 2 3 4 7]
    % Octal 133 = binary 1011011  →  taps at positions [1 3 4 6 7]
    g1 = [1 1 1 1 0 0 1];   % g1 in binary (MSB first)
    g2 = [1 0 1 1 0 1 1];   % g2 in binary (MSB first)
    K  = 7;                  % constraint length
    M  = K - 1;              % shift register memory (6 bits)

    % ── Zero-pad (tail bits) to flush the register ───────────────────
    bits_padded = [bits; zeros(M, 1)];
    Ntotal      = length(bits_padded);   % N + M

    % ── Shift register (state): 6 bits, initialized to zero ──────────
    reg = zeros(1, M);

    encoded_bits = zeros(2 * Ntotal, 1);

    for k = 1:Ntotal
        % Current input bit
        b = bits_padded(k);

        % Full shift register state: [current_input, reg(1..M)]
        sr = [b, reg];

        % XOR with generator polynomials (modulo-2 inner product)
        c1 = mod(sum(sr .* g1), 2);
        c2 = mod(sum(sr .* g2), 2);

        % Store encoded pair (interleaved: c1 c2 c1 c2 …)
        encoded_bits(2*k - 1) = c1;
        encoded_bits(2*k    ) = c2;

        % Shift register: shift right, insert new bit at left
        reg = [b, reg(1:end-1)];
    end

    % ── Metadata struct ───────────────────────────────────────────────
    info.rate           = 0.5;
    info.constraint_len = K;
    info.memory         = M;
    info.g1_octal       = 171;
    info.g2_octal       = 133;
    info.num_info_bits  = N;
    info.num_tail_bits  = M;
    info.num_enc_bits   = 2 * Ntotal;

end
