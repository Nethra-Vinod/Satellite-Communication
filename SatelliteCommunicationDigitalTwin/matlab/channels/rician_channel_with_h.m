function [fadedSignal, h] = rician_channel_with_h(signal, K_dB)
    % Convert K-factor from dB to linear
    K = 10^(K_dB/10);
    % Number of samples
    N = length(signal);
    % Line-of-sight component
    los = sqrt(K/(K+1));
    % Scattered component
    scatter = sqrt(1/(2*(K+1))) * ...
              (randn(N,1) + 1i*randn(N,1));
    % Rician channel coefficient
    h = los + scatter;
    % Apply channel
    fadedSignal = h .* signal;
end