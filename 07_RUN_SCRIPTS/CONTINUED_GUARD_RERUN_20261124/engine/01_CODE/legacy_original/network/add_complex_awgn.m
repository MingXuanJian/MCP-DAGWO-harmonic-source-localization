function U_noisy = add_complex_awgn(U_clean,SNR_dB)
    M = numel(U_clean); sigRms = norm(U_clean)/sqrt(M); noiseRms = sigRms*10^(-SNR_dB/20);
    noise = noiseRms/sqrt(2)*(randn(size(U_clean))+1j*randn(size(U_clean)));
    U_noisy = U_clean + noise;
end

%% ========================================================================
% IEEE33 network
% ========================================================================
