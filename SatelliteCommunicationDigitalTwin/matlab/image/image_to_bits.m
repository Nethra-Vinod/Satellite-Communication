% image_to_bits.m
% SatLink-DT — Phase 11: Image → Bit Stream converter.
%
% Converts a grayscale image file (or pixel matrix) into a flat column
% vector of bits (0/1, MSB-first per pixel byte) ready for transmission
% through the satellite channel.
%
% Delegates loading logic to the existing load_test_image.m when a
% filepath is provided.  Accepts a raw pixel matrix directly to avoid
% re-reading from disk on repeated calls.
%
% Usage:
%   [bits, meta] = image_to_bits(source)
%
% Inputs:
%   source — one of:
%            • char / string : filepath passed to load_test_image()
%            • uint8 matrix  : grayscale pixel matrix (rows×cols)
%            • (empty / omitted) : uses MATLAB built-in 'cameraman.tif'
%
% Outputs:
%   bits — column vector of double (0/1), length = rows*cols*8
%   meta — struct with fields:
%            .pixels   : original uint8 pixel matrix
%            .rows     : image height
%            .cols     : image width
%            .num_bits : total bits (= rows*cols*8)
%            .source   : description of the image source

function [bits, meta] = image_to_bits(source)

    if nargin < 1 || isempty(source)
        source = [];   % triggers load_test_image default
    end

    if ischar(source) || isstring(source)
        % ── Load from file via existing validated module ──────────
        img = load_test_image(char(source));
        pixels = img.pixels;
    elseif isnumeric(source)
        % ── Accept raw pixel matrix directly ──────────────────────
        pixels = im2uint8(source);
        if ndims(pixels) == 3
            pixels = rgb2gray(pixels);
        end
        fprintf('[image_to_bits] Using provided pixel matrix (%d x %d px).\n', ...
                size(pixels,1), size(pixels,2));
    else
        % ── Default: MATLAB built-in test image ───────────────────
        img = load_test_image();
        pixels = img.pixels;
    end

    pixels = uint8(pixels);
    [rows, cols] = size(pixels);
    num_bits     = rows * cols * 8;

    % ── Unpack pixels to bits (MSB first) ─────────────────────────
    % Each uint8 pixel → 8 bits: bit1 = MSB (2^7), bit8 = LSB (2^0)
    % Uses de2bi (MSB last) then flips columns → MSB first ordering.
    % This is consistent with load_test_image.m and exactly invertible
    % by bits_to_image.m.
    pv      = pixels(:);                         % (rows*cols)×1 uint8
    bit_mat = de2bi(pv, 8, 'left-msb');          % (rows*cols)×8, MSB first
    bits    = reshape(bit_mat', num_bits, 1);    % interleave: [b1 b2..b8 b1..] column

    bits = double(bits);

    meta.pixels   = uint8(pixels);
    meta.rows     = rows;
    meta.cols     = cols;
    meta.num_bits = num_bits;
    meta.source   = 'image_to_bits';

end
