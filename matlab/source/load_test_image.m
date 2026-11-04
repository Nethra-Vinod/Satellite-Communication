% load_test_image.m
% SatLink-DT — Phase 1: Load a test image and convert to a binary bit stream.
%
% Usage:
%   img = load_test_image(filepath)
%   img = load_test_image()          % uses built-in MATLAB 'cameraman.tif'
%
% Returns struct img with fields:
%   img.bits       — column vector of uint8 bits (0/1), MSB first per byte
%   img.num_bits   — total number of bits
%   img.pixels     — original grayscale pixel matrix (uint8)
%   img.rows       — image height in pixels
%   img.cols       — image width in pixels
%   img.filepath   — source file path used

function img = load_test_image(filepath)
    % ── Default to MATLAB built-in test image ──────────────────
    if nargin < 1 || isempty(filepath)
        filepath = 'cameraman.tif';   % 256×256 grayscale, ships with MATLAB
    end

    % ── Load and force grayscale uint8 ─────────────────────────
    raw = imread(filepath);
    if ndims(raw) == 3
        raw = rgb2gray(raw);          % collapse colour to grayscale
    end
    raw = im2uint8(raw);              % ensure uint8 range [0, 255]

    [rows, cols] = size(raw);

    % ── Convert pixels to bits (MSB first per byte) ────────────
    % Flatten to column vector of uint8 values, then unpack 8 bits each
    pixel_vector = raw(:);            % (rows*cols) × 1 uint8
    num_pixels   = numel(pixel_vector);
    num_bits_val = num_pixels * 8;

    bits = zeros(num_bits_val, 1, 'double');
    for k = 1:8
        % Bit k (1=MSB, 8=LSB): shift right by (8-k), mask LSB
        bits(k:8:end) = double(bitand(bitshift(pixel_vector, -(8-k)), uint8(1)));
    end

    % ── Package output ─────────────────────────────────────────
    img.bits     = bits;
    img.num_bits = num_bits_val;
    img.pixels   = raw;
    img.rows     = rows;
    img.cols     = cols;
    img.filepath = filepath;

    fprintf('[load_test_image] Loaded: %s  (%d x %d px, %d bits)\n', ...
            filepath, rows, cols, num_bits_val);
end
