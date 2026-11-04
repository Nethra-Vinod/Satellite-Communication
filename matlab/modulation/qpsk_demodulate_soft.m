% qpsk_demodulate_soft.m
% SatLink-DT — Phase 12 (AMC support): QPSK soft demodulator.
%
% Outputs Log-Likelihood Ratios (LLRs) for each bit pair in a received QPSK
% symbol, suitable for soft-decision Viterbi decoding.
%
% For QPSK with Gray mapping:
%   b0 (I axis) is mapped to +/- 1/sqrt(2)
%   b1 (Q axis) is mapped to +/- 1/sqrt(2)
%
% LLR definition:  LLR(k) = log[ P(b=0|r_k) / P(b=1|r_k) ]
% LLR for I-bit = (2 * sqrt(2) / σ²) * real(r)
% LLR for Q-bit = (2 * sqrt(2) / σ²) * imag(r)
%
% Usage:
%   [llr, bits] = qpsk_demodulate_soft(received, noise_var)
%
% Inputs:
%   received   — complex column vector of received QPSK samples
%   noise_var  — noise variance σ² (scalar)
%
% Outputs:
%   llr  — column vector of LLR values (length 2*Nsym)
%   bits — hard-decision bit vector (0/1), derived from sign of LLR

function [llr, bits] = qpsk_demodulate_soft(received, noise_var)
    received = received(:);
    Nsym = length(received);

    if nargin < 2 || isempty(noise_var)
        noise_var = var(received);
    end

    if noise_var <= 0
        error('qpsk_demodulate_soft: noise_var must be positive.');
    end

    % For QPSK, symbol energy is 1, so amplitude is A = 1/sqrt(2).
    % The distance between symbols is 2A = 2/sqrt(2) = sqrt(2).
    % The LLR formula for BPSK with amplitude A is LLR = (4A / N0) * r
    % N0 = 2 * noise_var_per_dimension. 
    % The simple LLR scaling is (2 * A / noise_var_total_complex) * r_component * 2
    % Actually, for LLR calculation where A = 1/sqrt(2):
    % LLR_I = (2 * sqrt(2) / noise_var) * real(received)
    % LLR_Q = (2 * sqrt(2) / noise_var) * imag(received)
    
    scale = 2 * sqrt(2) / noise_var;
    
    llr_I = scale * real(received);
    llr_Q = scale * imag(received);
    
    % Interleave I and Q LLRs: [I1, Q1, I2, Q2, ...]
    llr = zeros(2*Nsym, 1);
    llr(1:2:end) = llr_I;
    llr(2:2:end) = llr_Q;
    
    % Hard decision: LLR < 0 means bit 1 is more likely
    bits = double(llr < 0);
end
