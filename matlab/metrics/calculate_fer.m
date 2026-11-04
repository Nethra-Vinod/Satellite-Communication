% calculate_fer.m
% SatLink-DT — Phase 10: Frame Error Rate (FER) metric
%
% Computes the Frame Error Rate (FER) by partitioning a bit stream into
% fixed-size frames and counting frames containing at least one bit error.
%
% FER is more relevant than BER at the application layer: a single bit
% error in a telemetry frame corrupts the entire frame. FEC coding
% dramatically reduces both BER and FER.
%
% Usage:
%   [fer, num_frame_errors, num_frames] = calculate_fer(tx_bits, rx_bits, frame_size)
%
% Inputs:
%   tx_bits    — transmitted bit vector (0/1), column or row
%   rx_bits    — received/decoded bit vector (0/1), same length as tx_bits
%   frame_size — number of bits per frame (default: 188*8 = 1504 bits,
%                matching MPEG-2 TS / DVB-S2 transport stream frame size)
%
% Outputs:
%   fer              — Frame Error Rate in [0, 1]
%   num_frame_errors — number of frames with ≥1 bit error
%   num_frames       — total number of complete frames evaluated
%
% Notes:
%   Trailing bits that don't fill a complete frame are discarded.

function [fer, num_frame_errors, num_frames] = calculate_fer(tx_bits, rx_bits, frame_size)

    if nargin < 3 || isempty(frame_size)
        frame_size = 1504;    % 188 bytes × 8 bits (MPEG-2 TS packet size)
    end

    tx_bits = tx_bits(:);
    rx_bits = rx_bits(:);

    if length(tx_bits) ~= length(rx_bits)
        error('calculate_fer: tx_bits and rx_bits must have the same length.');
    end

    N          = length(tx_bits);
    num_frames = floor(N / frame_size);

    if num_frames == 0
        warning('calculate_fer: bit stream shorter than one frame (%d < %d bits). FER undefined.', ...
                N, frame_size);
        fer = NaN;
        num_frame_errors = 0;
        return;
    end

    % Truncate to whole frames
    tx_frames = reshape(tx_bits(1 : num_frames * frame_size), frame_size, num_frames);
    rx_frames = reshape(rx_bits(1 : num_frames * frame_size), frame_size, num_frames);

    % A frame has an error if any bit within it differs
    frame_has_error  = any(tx_frames ~= rx_frames, 1);   % 1 x num_frames logical
    num_frame_errors = sum(frame_has_error);
    fer              = num_frame_errors / num_frames;

end
