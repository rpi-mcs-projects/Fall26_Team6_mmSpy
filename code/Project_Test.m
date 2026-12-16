aws  = input('Do you want a fixed frequency or AudioMNIST? (1/2): ');
aws2 = input('Do you want noise applied to the signal in the time domain or phase? (1/2): ');
fs   = 8000;
input_file = "2_02_0.wav";
% AudioMNIST dataset found at https://github.com/soerenab/AudioMNIST/tree/master/data

% Initial test of Project
if aws == 2
    [x_og, fs_og] = audioread(input_file);
    x_og = resample(x_og, fs, fs_og);
elseif aws == 1
    pad  = zeros(round(0.15 * fs), 1);
    t    = (0:round(0.5 * fs)-1)' / fs;
    tone = 0.024 * sin(2 * pi * 1000 * t);
    x_og = [pad; tone];
end

% Normalize to 0.024 rad vibration scale
x_og     = x_og - mean(x_og);
x_scaled = (x_og / max(abs(x_og))) * 0.024;

% Parameters for STFT & spectral subtraction
window   = hamming(256, 'periodic');
noverlap = 192;
nfft     = 256;
a = 2;
b = 0.04;

% Clean reference spectrogram & active-speech mask
x_ref = bandpass(x_scaled, [80 2000], fs);
[S_ref, F, T] = stft(x_ref, fs, 'Window', window, 'OverlapLength', noverlap, 'FFTLength', nfft);
S_ref  = abs(S_ref);
mask   = abs(F) >= 80 & abs(F) <= 2000;
active = mean(S_ref(mask,:).^2, 1) > 1e-6;

% Set realistic SNR sweep range based on noise domain
if aws2 == 1
    snr_list = -5:2.5:20;     
    x_label  = 'Time-Domain Audio SNR (dB)';
elseif aws2 == 2
    snr_list = 35:2.5:60;    
    x_label  = 'I/Q Carrier SNR (dB)';
end

num_trials = 10;              % Average across 10 random noise runs per SNR
lsd_noisy  = zeros(size(snr_list));
lsd_clean  = zeros(size(snr_list));
mid_idx    = ceil(length(snr_list) / 2);

for i = 1:length(snr_list)
    SNR = snr_list(i);
    noisy_trials = zeros(1, num_trials);
    clean_trials = zeros(1, num_trials);

    for k = 1:num_trials
        % Adding Noise
        if aws2 == 1
            x = awgn(x_scaled, SNR, "measured");
        elseif aws2 == 2
            z_clean = exp(1j * x_scaled);
            z_noisy = awgn(z_clean, SNR, 'measured');
            x = unwrap(angle(z_noisy));
            x = x - mean(x);
        end

        % Bandpass & STFT
        y = bandpass(x, [80 2000], fs);
        Y = stft(y, fs, 'Window', window, 'OverlapLength', noverlap, 'FFTLength', nfft);
        magnitude = abs(Y);

        % Spectral Subtraction
        noise_limit = T <= 0.08;
        noise_mag   = mean(magnitude(:, noise_limit), 2);
        clean_mag   = max(magnitude - a * noise_mag, b * magnitude);

        % LSDD
        noisy_trials(k) = mean(sqrt(mean((10 * log10((S_ref(mask, active).^2 + 1e-8) ./ (magnitude(mask, active).^2 + 1e-8))).^2, 1)));
        clean_trials(k) = mean(sqrt(mean((10 * log10((S_ref(mask, active).^2 + 1e-8) ./ (clean_mag(mask, active).^2 + 1e-8))).^2, 1)));

        % Save midpoint SNR realization for spectrograms & test.wav
        if i == mid_idx && k == 1
            x_mid   = x;
            y_mid   = y;
            S_hat   = clean_mag .* exp(1j * angle(Y));
            x_clean = real(istft(S_hat, fs, 'Window', window, 'OverlapLength', noverlap, 'FFTLength', nfft));
        end
    end

    lsd_noisy(i) = mean(noisy_trials);
    lsd_clean(i) = mean(clean_trials);
end

% Middle SNR
figure(1);
subplot(2, 2, 1);
spectrogram(x_og, window, noverlap, nfft, fs, "yaxis");
title("Original Plot");

subplot(2, 2, 2);
spectrogram(x_mid, window, noverlap, nfft, fs, "yaxis");
title(sprintf("Noisy Plot (SNR = %.1f dB)", snr_list(mid_idx)));

subplot(2, 2, 3);
spectrogram(y_mid, window, noverlap, nfft, fs, "yaxis");
title("Bandpass Filtered Plot");

subplot(2, 2, 4);
spectrogram(x_clean, window, noverlap, nfft, fs, "yaxis");
title("Spectral Subtracted Plot");

% SNR vs. LSDD Plot
figure(2);
hold off;
plot(snr_list, lsd_noisy, '-o', 'LineWidth', 1.6, 'MarkerSize', 6);
hold on;
plot(snr_list, lsd_clean, '-s', 'LineWidth', 1.6, 'MarkerSize', 6);
hold off;
grid on;
xlabel(x_label);
ylabel('LSDD (dB)');
title('SNR vs. LSDD (Before and After Spectral Subtraction)');
legend('Noisy (Bandpass Only)', 'Denoised (Spectral Subtraction)', 'Location', 'northeast');

% Resulting File (from midpoint SNR)
x_clean = x_clean / max(abs(x_clean)) * 0.9;
audiowrite("final.wav", x_clean, fs);
