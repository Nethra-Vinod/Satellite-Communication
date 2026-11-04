% bpsk_demodulate_soft.m
% SatLink-DT — Phase 2: BPSK soft demodulator — outputs Log-Likelihood Ratios.
%
% LLR definition:  LLR(k) = log[ P(b=0|r_k) / P(b=1|r_k) ]
%
% For BPSK over AWGN with real received samples r and noise variance σ²:
%   LLR(k) = (2 / σ²) * r(k)
%
% Positive LLR → bit=0 more likely.  Negative LLR → bit=1 more likely.
% Hard decision:  bit = (LLR < 0)
%
% Usage:
%   [llr, bits] = bpsk_demodulate_soft(received, noise_var)
%
% Inputs:
%   received   — real column vector of received BPSK samples
%   noise_var  — noise variance σ² (scalar). If unknown, pass [] to use
%                the sample variance of received as a rough estimate.
%
% Outputs:
%   llr  — column vector of LLR values (real, same length as received)
%   bits — hard-decision bit vector (0/1), derived from sign of LLR

function [llr, bits] = bpsk_demodulate_soft(received, noise_var)
    received = real(received(:));   % BPSK: only real part is data-bearing

    % ── Noise variance fallback ───────────────────────────────
    if nargin < 2 || isempty(noise_var)
        % Estimate σ² from received signal (rough; use only when σ² unknown)
        noise_var = var(received);
        warning(['bpsk_demodulate_soft: noise_var not provided. ' ...
                 'Using estimated value %.4e.'], noise_var);
    end

    if noise_var <= 0
        error('bpsk_demodulate_soft: noise_var must be positive.');
    end

    % ── Compute LLR ──────────────────────────────────────────
    llr = (2 / noise_var) * received;

    % ── Hard decision from LLR ────────────────────────────────
    bits = double(llr < 0);   % LLR < 0  →  bit = 1
end
