% calculate_ssim.m
% SatLink-DT — Phase 11: Structural Similarity Index (SSIM) metric.
%
% SSIM assesses perceptual image quality by comparing luminance, contrast,
% and structural information between the original and reconstructed image.
% Unlike PSNR, SSIM correlates better with human visual perception.
%
% Formula (Wang et al. 2004):
%   SSIM(x,y) = [l(x,y)]^α · [c(x,y)]^β · [s(x,y)]^γ
%
% With α=β=γ=1 and combined into the standard single-window form:
%   SSIM(x,y) = (2μx·μy + C1)(2σxy + C2)
%               ─────────────────────────────
%               (μx² + μy² + C1)(σx² + σy² + C2)
%
% Where:
%   μx, μy     — local mean of x, y
%   σx², σy²   — local variance of x, y
%   σxy        — local covariance of x and y
%   C1 = (K1·L)²,  C2 = (K2·L)²,  L=255, K1=0.01, K2=0.03
%
% This implementation uses an 11×11 Gaussian window (σ=1.5) averaged
% over all pixels — no Image Processing Toolbox required.
%
% Global MSSIM is the mean of per-window SSIM values.
% SSIM ∈ [-1, 1]; 1 = identical, 0 = no structural similarity.
%
% Usage:
%   [ssim_val, ssim_map] = calculate_ssim(original, reconstructed)
%
% Inputs:
%   original      — original grayscale image (uint8 or double)
%   reconstructed — reconstructed image (same size)
%
% Outputs:
%   ssim_val — mean SSIM scalar (global quality score)
%   ssim_map — per-pixel SSIM map (same size as input images)
%
% Reference:
%   Wang, Z. et al. (2004). "Image quality assessment: From error visibility
%   to structural similarity." IEEE Trans. Image Process., 13(4), 600–612.

function [ssim_val, ssim_map] = calculate_ssim(original, reconstructed)

    % ── Constants ─────────────────────────────────────────────────────
    L  = 255;           % dynamic range (uint8)
    K1 = 0.01;
    K2 = 0.03;
    C1 = (K1 * L)^2;   % 6.5025
    C2 = (K2 * L)^2;   % 58.5225

    % ── Normalise to double [0, 1] for numerical stability ────────────
    x = double(original)     / L;
    y = double(reconstructed) / L;

    C1n = (K1)^2;   % scaled C1 for [0,1] range
    C2n = (K2)^2;   % scaled C2 for [0,1] range

    % ── Build 11×11 Gaussian window (σ = 1.5) ─────────────────────────
    win_size = 11;
    sigma    = 1.5;
    [gx, gy] = meshgrid(-(win_size-1)/2 : (win_size-1)/2);
    gauss_win = exp(-(gx.^2 + gy.^2) / (2 * sigma^2));
    gauss_win = gauss_win / sum(gauss_win(:));   % normalise to sum=1

    % ── Local statistics via 2D convolution ───────────────────────────
    mu_x  = conv2(x, gauss_win, 'valid');
    mu_y  = conv2(y, gauss_win, 'valid');

    mu_x2 = mu_x .^ 2;
    mu_y2 = mu_y .^ 2;
    mu_xy = mu_x .* mu_y;

    sig_x2  = conv2(x .* x, gauss_win, 'valid') - mu_x2;
    sig_y2  = conv2(y .* y, gauss_win, 'valid') - mu_y2;
    sig_xy  = conv2(x .* y, gauss_win, 'valid') - mu_xy;

    % ── Per-window SSIM map ────────────────────────────────────────────
    numerator   = (2 * mu_xy  + C1n) .* (2 * sig_xy  + C2n);
    denominator = (mu_x2 + mu_y2 + C1n) .* (sig_x2 + sig_y2 + C2n);

    ssim_map_valid = numerator ./ denominator;

    % ── Embed valid region back into full-image-sized map ─────────────
    ssim_map = zeros(size(x));
    pad = (win_size - 1) / 2;
    ssim_map(pad+1:end-pad, pad+1:end-pad) = ssim_map_valid;

    % ── Global SSIM = mean over valid (windowed) pixels ────────────────
    ssim_val = mean(ssim_map_valid(:));

end
