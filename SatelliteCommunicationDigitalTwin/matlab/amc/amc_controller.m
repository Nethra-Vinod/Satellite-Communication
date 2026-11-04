% amc_controller.m
% SatLink-DT — Phase 12: Rule-Based Adaptive Modulation and Coding (AMC)
%
% Deterministic rule-based controller that selects the optimal modulation
% and coding scheme based on the measured channel SNR.
% 
% Modes defined to target BER <= 10^-4:
%   Mode 1: BPSK + FEC (Rate 1/2) | SNR < 5 dB       | Robustest, lowest throughput
%   Mode 2: QPSK + FEC (Rate 1/2) | 5 <= SNR < 11 dB | Moderate robustness and throughput
%   Mode 3: QPSK + No FEC         | SNR >= 11 dB     | Max throughput, clear sky
%
% Usage:
%   state = amc_controller(snr_estimate_dB)
%
% Input:
%   snr_estimate_dB — measured or estimated Signal-to-Noise Ratio in dB
%
% Output:
%   state — struct containing the AMC decision:
%           .mode_idx   : 1, 2, or 3
%           .modulation : 'BPSK' or 'QPSK'
%           .fec        : true (ON) or false (OFF)
%           .efficiency : Spectral efficiency in bits/symbol (0.5, 1.0, 2.0)
%           .name       : String description of the mode

function state = amc_controller(snr_estimate_dB)

    % Define thresholds (in dB)
    THRESH_QPSK_FEC = 5.0;
    THRESH_QPSK_UNC = 11.0;

    if snr_estimate_dB < THRESH_QPSK_FEC
        % Mode 1: Deep fade, maximize robustness
        state.mode_idx   = 1;
        state.modulation = 'BPSK';
        state.fec        = true;
        state.efficiency = 0.5;
        state.name       = 'BPSK + FEC (Rate 1/2)';
        
    elseif snr_estimate_dB < THRESH_QPSK_UNC
        % Mode 2: Moderate conditions
        state.mode_idx   = 2;
        state.modulation = 'QPSK';
        state.fec        = true;
        state.efficiency = 1.0;
        state.name       = 'QPSK + FEC (Rate 1/2)';
        
    else
        % Mode 3: Clear sky, maximize throughput
        state.mode_idx   = 3;
        state.modulation = 'QPSK';
        state.fec        = false;
        state.efficiency = 2.0;
        state.name       = 'QPSK (Uncoded)';
    end

end
