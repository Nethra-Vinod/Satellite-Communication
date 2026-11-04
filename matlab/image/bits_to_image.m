% bits_to_image.m
% SatLink-DT — Phase 11: Bit Stream → Image reconstructor.
%
% Converts a received/decoded bit vector back into a uint8 grayscale
% pixel matrix.  This is the exact inverse of image_to_bits.m.
%
% Bit packing convention (must match image_to_bits.m):
%   Each pixel is 8 bits, MSB first.
%   bits(1) = MSB of pixel 1, bits(8) = LSB of pixel 1, etc.
%
% Usage:
%   [pixels, clipped] = bits_to_image(bits, rows, cols)
%
% Inputs:
%   bits  — received bit vector (0/1), length = rows*cols*8
%           Values outside {0,1} are hard-thresholded at 0.5.
%   rows  — image height in pixels
%   cols  — image width in pixels
%
% Outputs:
%   pixels  — uint8 grayscale pixel matrix, size [rows × cols]
%   clipped — number of bit values outside {0,1} that were thresholded
%             (diagnostic only; should be 0 for correctly decoded bits)

function [pixels, clipped] = bits_to_image(bits, rows, cols)

    bits = bits(:);
    expected = rows * cols * 8;

    if length(bits) ~= expected
        error(['bits_to_image: bit vector length (%d) does not match ' ...
               'rows*cols*8 = %d*%d*8 = %d.'], ...
              length(bits), rows, cols, expected);
    end

    % ── Hard-threshold any non-binary values (e.g. un-decoded soft bits) ──
    clipped = sum(bits ~= 0 & bits ~= 1);
    bits    = double(bits >= 0.5);   % threshold: values ≥ 0.5 → 1

    % ── Pack 8 bits per pixel (MSB first) → uint8 value ───────────────
    % Reshape to [8 × num_pixels], each column is one pixel's bits
    b_matrix = reshape(bits, 8, rows * cols);   % 8 × N

    % Weights: MSB first → [128 64 32 16 8 4 2 1]
    weights  = 2.^(7:-1:0)';                    % 8×1 column

    pixel_vals = uint8((weights' * b_matrix)');  % (N×1) uint8

    % ── Reshape to image ──────────────────────────────────────────────
    pixels = reshape(pixel_vals, rows, cols);

end
