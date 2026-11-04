% dynamic_scenario_engine.m
% SatLink-DT — Phase 13: Dynamic Scenario Engine
%
% Simulates a time-varying satellite communications link where distance,
% weather/rain rate, velocity/Doppler, and fading evolve dynamically over time.
%
% At each time step:
%   1. Updates physical link parameters (Distance, Rain, Velocity, Rician K).
%   2. Computes dynamic channel degradation using dynamic_satellite_channel().
%   3. Feeds measured SNR into amc_controller() to select optimal AMC mode:
%      - Mode 1: BPSK + FEC (Rate 1/2) | SNR < 5 dB       | Eff: 0.5 b/sym
%      - Mode 2: QPSK + FEC (Rate 1/2) | 5 <= SNR < 11 dB | Eff: 1.0 b/sym
%      - Mode 3: QPSK Uncoded         | SNR >= 11 dB     | Eff: 2.0 b/sym
%   4. Simulates bit & image transmission through transmitter, channel,
%      MMSE equalizer, Doppler compensator, and Viterbi decoder.
%   5. Compares dynamic AMC against Fixed Mode 1 and Fixed Mode 3 baselines.
%   6. Records SNR, BER, FER, Throughput, PSNR, SSIM, and AMC Mode history.

function results = dynamic_scenario_engine(scenario_cfg, p)

    if nargin < 2 || isempty(p)
        p = system_params();
    end

    % ── Default Scenario Settings ──────────────────────────────────────────
    time_vec    = scenario_cfg.time_vec;
    N_steps     = length(time_vec);
    dist_m      = scenario_cfg.dist_km * 1000;
    rain_mmhr   = scenario_cfg.rain_mmhr;
    v_rel_mps   = scenario_cfg.v_rel_mps;
    eff_path_km = get_field_default(scenario_cfg, 'eff_path_km', 5);
    K_dB        = get_field_default(scenario_cfg, 'K_dB', 10);
    num_bits    = get_field_default(scenario_cfg, 'num_bits', 20000);
    frame_size  = get_field_default(scenario_cfg, 'frame_size', 1000);
    
    fs_Hz       = get_field_default(scenario_cfg, 'fs_Hz', 10e6); % 10 MHz symbol rate
    
    has_image   = isfield(scenario_cfg, 'image_pixels') && ~isempty(scenario_cfg.image_pixels);
    if has_image
        orig_img = scenario_cfg.image_pixels;
        [img_bits, meta] = image_to_bits(orig_img);
        num_info_bits = meta.num_bits;
    else
        num_info_bits = num_bits;
        img_bits = generate_bits(num_info_bits);
    end

    % ── Preallocate Results Telemetry ──────────────────────────────────────
    results.time            = time_vec;
    results.dist_km         = scenario_cfg.dist_km;
    results.rain_mmhr       = rain_mmhr;
    results.v_rel_mps       = v_rel_mps;
    
    results.SNR_dB          = zeros(1, N_steps);
    results.Prx_dBW         = zeros(1, N_steps);
    results.fspl_dB         = zeros(1, N_steps);
    results.atten_dB        = zeros(1, N_steps);
    results.fd_Hz           = zeros(1, N_steps);
    
    results.mode_amc        = zeros(1, N_steps);
    results.eff_amc         = zeros(1, N_steps);
    results.ber_amc         = zeros(1, N_steps);
    results.fer_amc         = zeros(1, N_steps);
    results.thru_amc_Mbps   = zeros(1, N_steps);
    
    results.ber_fixed1      = zeros(1, N_steps);
    results.fer_fixed1      = zeros(1, N_steps);
    results.thru_fixed1_Mbps= zeros(1, N_steps);
    
    results.ber_fixed3      = zeros(1, N_steps);
    results.fer_fixed3      = zeros(1, N_steps);
    results.thru_fixed3_Mbps= zeros(1, N_steps);
    
    if has_image
        results.psnr_amc    = zeros(1, N_steps);
        results.ssim_amc    = zeros(1, N_steps);
        results.psnr_fixed1 = zeros(1, N_steps);
        results.psnr_fixed3 = zeros(1, N_steps);
    end

    fprintf('Executing Dynamic Scenario Engine over %d time steps...\n', N_steps);
    
    for t = 1:N_steps
        d_m = dist_m(t);
        r_r = rain_mmhr(t);
        v_m = v_rel_mps(t);
        
        % 1. Link Budget & Expected Channel SNR
        [~, SNR_clear_dB, ~] = satellite_link_budget(d_m, fs_Hz, p);
        atten_dB = rain_attenuation(r_r, p.freq_Hz, eff_path_km);
        expected_snr_dB = SNR_clear_dB - atten_dB;
        
        % 2. Select AMC Mode based on SNR threshold (5 dB / 11 dB)
        amc_state = amc_controller(expected_snr_dB);
        
        results.mode_amc(t) = amc_state.mode_idx;
        results.eff_amc(t)  = amc_state.efficiency;
        
        % 3. Run AMC Simulation
        rng(100 + t);
        [rx_bits_amc, snr_act, m_channel] = simulate_step(img_bits, ...
            amc_state.modulation, amc_state.fec, d_m, r_r, v_m, eff_path_km, K_dB, fs_Hz, p);
            
        results.SNR_dB(t)   = snr_act;
        results.Prx_dBW(t)  = m_channel.Prx_dBW;
        results.fspl_dB(t)  = m_channel.fspl_dB;
        results.atten_dB(t) = m_channel.atten_dB;
        results.fd_Hz(t)    = m_channel.fd_Hz;
        
        results.ber_amc(t)  = calculate_ber(img_bits, rx_bits_amc);
        results.fer_amc(t)  = calculate_fer(img_bits, rx_bits_amc, frame_size);
        results.thru_amc_Mbps(t) = (amc_state.efficiency * fs_Hz) / 1e6;
        
        % 4. Run Fixed Baseline Mode 1 (BPSK + FEC, Rate 1/2)
        rng(100 + t);
        [rx_bits_f1, ~]     = simulate_step(img_bits, 'BPSK', true, ...
            d_m, r_r, v_m, eff_path_km, K_dB, fs_Hz, p);
        results.ber_fixed1(t)       = calculate_ber(img_bits, rx_bits_f1);
        results.fer_fixed1(t)       = calculate_fer(img_bits, rx_bits_f1, frame_size);
        results.thru_fixed1_Mbps(t) = (0.5 * fs_Hz) / 1e6;
        
        % 5. Run Fixed Baseline Mode 3 (QPSK Uncoded)
        rng(100 + t);
        [rx_bits_f3, ~]     = simulate_step(img_bits, 'QPSK', false, ...
            d_m, r_r, v_m, eff_path_km, K_dB, fs_Hz, p);
        results.ber_fixed3(t)       = calculate_ber(img_bits, rx_bits_f3);
        results.fer_fixed3(t)       = calculate_fer(img_bits, rx_bits_f3, frame_size);
        results.thru_fixed3_Mbps(t) = (2.0 * fs_Hz) / 1e6;
        
        % 6. Image Metrics (if image provided)
        if has_image
            recon_amc = bits_to_image(rx_bits_amc, size(orig_img,1), size(orig_img,2));
            recon_f1  = bits_to_image(rx_bits_f1,  size(orig_img,1), size(orig_img,2));
            recon_f3  = bits_to_image(rx_bits_f3,  size(orig_img,1), size(orig_img,2));
            
            [results.psnr_amc(t), ~]    = calculate_psnr(orig_img, recon_amc);
            [results.ssim_amc(t), ~]    = calculate_ssim(orig_img, recon_amc);
            [results.psnr_fixed1(t), ~] = calculate_psnr(orig_img, recon_f1);
            [results.psnr_fixed3(t), ~] = calculate_psnr(orig_img, recon_f3);
        end
    end

    fprintf('Dynamic Scenario Engine completed successfully.\n');

end

% ── Helper: Simulate single time step link ─────────────────────────────────
function [rx_bits, snr_actual, metrics] = simulate_step(info_bits, mod_type, use_fec, ...
    dist, rain, v, path, K, fs, p)

    num_info = length(info_bits);

    % Transmitter
    if use_fec
        [tx_bits, ~] = conv_encode(info_bits);
    else
        tx_bits = info_bits;
    end
    
    if strcmp(mod_type, 'BPSK')
        tx_sym = bpsk_modulate(tx_bits);
    else
        tx_sym = qpsk_modulate(tx_bits);
    end
    
    % Dynamic Channel
    [rx_sym, metrics] = dynamic_satellite_channel(tx_sym, fs, dist, rain, v, path, K, p);
    snr_actual = metrics.SNR_dB;
    
    % Receiver DSP
    noise_var = mean(abs(tx_sym).^2) / 10^(snr_actual/10);
    rx_eq = mmse_equalizer(doppler_compensator(rx_sym, metrics.fd_Hz, fs), metrics.h, noise_var);
    
    % Demodulation & Decoding
    if use_fec
        if strcmp(mod_type, 'BPSK')
            [llr, ~] = bpsk_demodulate_soft(rx_eq, noise_var);
        else
            [llr, ~] = qpsk_demodulate_soft(rx_eq, noise_var);
        end
        rx_bits = viterbi_decode(llr, num_info, 'soft');
    else
        if strcmp(mod_type, 'BPSK')
            rx_bits = bpsk_demodulate(rx_eq);
        else
            rx_bits = qpsk_demodulate(rx_eq);
        end
    end
end

function val = get_field_default(s, field, default_val)
    if isfield(s, field) && ~isempty(s.(field))
        val = s.(field);
    else
        val = default_val;
    end
end
