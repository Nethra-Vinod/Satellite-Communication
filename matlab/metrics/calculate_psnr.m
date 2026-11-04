% calculate_psnr.m
% SatLink-DT — Phase 11: Peak Signal-to-Noise Ratio (PSNR) metric.
%
% PSNR measures the ratio of the peak possible signal power to the power
% of the distortion (mean squared error) between the original and
% reconstructed image.  Higher is better.
%
% Formula:
%   MSE  = mean( (original(:) - reconstructed(:)).^2 )
%   PSNR = 10 * log10( MAX_VAL^2 / MSE )         [dB]
%
% For uint8 images, MAX_VAL = 255.
% PSNR = Inf if the images are identical (MSE = 0).
%
% Interpretation (grayscale):
%   > 40 dB  — excellent, near-lossless
%   30–40 dB — good quality, minor artefacts
%   20–30 dB — acceptable
%   < 20 dB  — poor, heavy distortion visible
%
% Usage:
%   [psnr_dB, mse] = calculate_psnr(original, reconstructed)
%   [psnr_dB, mse] = calculate_psnr(original, reconstructed, max_val)
%
% Inputs:
%   original      — original image (uint8 or double matrix)
%   reconstructed — reconstructed image (same size as original)
%   max_val       — (optional) peak value, default 255 for uint8
%
% Outputs:
%   psnr_dB — PSNR in dB (scalar, Inf if MSE=0)
%   mse     — Mean Squared Error (scalar)

function [psnr_dB, mse] = calculate_psnr(original, reconstructed, max_val)

    if nargin < 3 || isempty(max_val)
        max_val = 255;
    end

    orig  = double(original(:));
    recon = double(reconstructed(:));

    if length(orig) ~= length(recon)
        error('calculate_psnr: images must have the same number of elements.');
    end

    mse = mean((orig - recon).^2);

    if mse == 0
        psnr_dB = Inf;
    else
        psnr_dB = 10 * log10(max_val^2 / mse);
    end

end
