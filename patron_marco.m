% Code-only extraction from patron_marco.mlx; original Live Script preserved separately.
% Generated for inspection; not executed or independently validated.

clear; clc;
fs_total=[100 200 50 200 200 200 200 200];   % Frecuencias de muestreo de todas las señales
num_signals = 8;

dataDir = fullfile(fileparts(mfilename('fullpath')), 'data');
signal_prefix = fullfile(dataDir, 'excerpt');
hypno_prefix  = fullfile(dataDir, 'Hypnogram_excerpt');

% MATRICES PARA GUARDAR RESULTADOS
all_sp_rate = zeros(num_signals,1);
all_snr_sp  = zeros(num_signals,1);

n_sig=1;

requiredFiles = {sprintf("%s%d.txt", signal_prefix, n_sig), ...
    sprintf("%s%d.txt", hypno_prefix, n_sig), ...
    fullfile(dataDir, sprintf('Visual_scoring1_excerpt%d.txt', n_sig)), ...
    fullfile(dataDir, sprintf('Visual_scoring2_excerpt%d.txt', n_sig))};
for inputIndex = 1:numel(requiredFiles)
    if ~isfile(requiredFiles{inputIndex})
        error('sleepSpindle:MissingInput', ...
            'Input file not found: %s. See data/README.md.', requiredFiles{inputIndex});
    end
end

fs=fs_total(n_sig);
fprintf("\nProcesando señal %d de %d...\n", n_sig, num_signals);

signal_file = sprintf("%s%d.txt", signal_prefix, n_sig);
raw = fileread(signal_file);      % leer como texto
raw = strrep(raw, ',', '.');      % cambiar coma → punto
eeg = str2double(strsplit(raw));  % convertir a números
eeg = eeg(~isnan(eeg));           % limpiar NaN
eeg = eeg(:);
t = (0:length(eeg)-1)/fs;

hypno_file = sprintf("%s%d.txt", hypno_prefix, n_sig);
fid = fopen(hypno_file, 'r');
fgetl(fid);                       % saltar "[Hypnogram]"
hypno = fscanf(fid, '%f');
fclose(fid);
hypno_time = (0:length(hypno)-1)*5;

%Archivos de spindles 
file_E1 = fullfile(dataDir, sprintf('Visual_scoring1_excerpt%d.txt', n_sig));  % Experto 1
file_E2 = fullfile(dataDir, sprintf('Visual_scoring2_excerpt%d.txt', n_sig));  % Experto 2

%Cargar Experto 1
fid = fopen(file_E1,'r');
fgetl(fid);  % saltar cabecera
data1 = fscanf(fid,'%f %f',[2 Inf])';
fclose(fid);

sp1_start = data1(:,1);
sp1_dur   = data1(:,2);
sp1_end   = sp1_start + sp1_dur;

%Cargar Experto 2
fid = fopen(file_E2,'r');
fgetl(fid);  % saltar cabecera
data2 = fscanf(fid,'%f %f',[2 Inf])';
fclose(fid);

sp2_start = data2(:,1);
sp2_dur   = data2(:,2);
sp2_end   = sp2_start + sp2_dur;

%Tiempo máximo de cada experto para ver dónde dejan de anotar
t_max_E1 = max(sp1_end);
t_max_E2 = max(sp2_end);

%Tiempo común para recortar eventos al tiempo máximo
t_common = min(t_max_E1, t_max_E2); 
valid_E1 = sp1_end <= t_common;
valid_E2 = sp2_end <= t_common;

E1_sp = [sp1_start(valid_E1) sp1_end(valid_E1)];
E2_sp = [sp2_start(valid_E2) sp2_end(valid_E2)];

GT_sp = []; 

%Comparación de eventos
num_sp_E1 = size(E1_sp,1);
num_sp_E2 = size(E2_sp,1);
matched_E1E2 = false(num_sp_E2,1);
match_idx_E1 = nan(num_sp_E2,1);   % índice del E1 emparejado


for i = 1:num_sp_E1
    e1_ini = E1_sp(i,1); %inicio del spindle i del experto 1
    e1_fin = E1_sp(i,2);

    for j = 1:num_sp_E2
        e2_ini = E2_sp(j,1); %inicio del spindle j del experto 2
        e2_fin = E2_sp(j,2);

        %Solapamiento temporal
        if e1_ini <= e2_fin && e1_fin >= e2_ini
            matched_E1E2(j) = true;
            match_idx_E1(j) = i;   % guardar quién hizo match
            gt_start = max(e1_ini, e2_ini);
            gt_end   = min(e1_fin, e2_fin);
            if gt_start < gt_end
                GT_sp = [GT_sp; gt_start, gt_end];
            end
        end
    end
end

%Salida
fprintf('\nCOMPARACIÓN EXPERTO 1 vs EXPERTO 2 de la señal %d\n',n_sig);
fprintf('Tiempo máximo E1: %.2f s\n', t_max_E1);
fprintf('Tiempo máximo E2: %.2f s\n', t_max_E2);
fprintf('Tiempo común:     %.2f s\n', t_common);

fprintf('Spindles E1: %d\n', num_sp_E1);
fprintf('Spindles E2: %d\n', num_sp_E2);
fprintf('Spindles E1 ∩ E2: %d\n',sum(matched_E1E2));

% Resultados
num_GT = size(GT_sp, 1);
fprintf('Spindles en el nuevo GT único: %d\n', num_GT);




%CONFIGURACIÓN
example_num = 1;
margin = 0.5;        % segundos antes y después para contexto


matched_E2_idx = find(matched_E1E2);

if example_num > length(matched_E2_idx)
    error('example_num excede el número de spindles coincidentes');
end

j = matched_E2_idx(example_num);   % índice en E2
i = match_idx_E1(j);               % índice correspondiente en E1

% Ventana temporal
t_ini = min(E1_sp(i,1), E2_sp(j,1)) - margin;
t_fin = max(E1_sp(i,2), E2_sp(j,2)) + margin;
t_ini = max(t_ini, 0);

% Índices del EEG
idx_ini = floor(t_ini * fs) + 1;
idx_fin = ceil(t_fin * fs);
idx_fin = min(idx_fin, length(eeg));

% Tiempo local
t_plot = (idx_ini:idx_fin)/fs;
eeg_plot = eeg(idx_ini:idx_fin);

%% --- Gráfica ---
figure;
plot(t_plot, eeg_plot, 'k'); hold on

% Spindle E1
xline(E1_sp(i,1), 'b--', 'LineWidth', 1.5);
xline(E1_sp(i,2), 'b--', 'LineWidth', 1.5);

% Spindle E2
xline(E2_sp(j,1), 'r--', 'LineWidth', 1.5);
xline(E2_sp(j,2), 'r--', 'LineWidth', 1.5);


legend('EEG', 'E1 inicio/fin','', 'E2 inicio/fin','');
xlabel('Tiempo (s)');
ylabel('EEG (\muV)');
title(sprintf('Matching #%d | Señal %d', example_num, n_sig));

% %CONFIGURACIÓN
% focus_expert = 1;      % 1 = E1, 2 = E2
% example_idx  = 1;      % índice del spindle no matching que quieres ver
% margin       = 0.5;    % segundos antes y después para contexto
% line_width   = 1.5;
% 
% %Spindles no matching
% if focus_expert == 1
%     unmatched_idx = find(~ismember(1:num_sp_E1, match_idx_E1));
%     sp_start = E1_sp(:,1);
%     sp_end   = E1_sp(:,2);
% elseif focus_expert == 2
%     unmatched_idx = find(~matched_E1E2);
%     sp_start = E2_sp(:,1);
%     sp_end   = E2_sp(:,2);
% else
%     error('focus_expert debe ser 1 o 2');
% end
% 
% num_unmatched = length(unmatched_idx);
% fprintf('\nSpindles no-matching E1: %d | E2: %d\n', sum(~ismember(1:num_sp_E1, match_idx_E1)), sum(~matched_E1E2));
% 
% %Seleccionar spindle actual
% if example_idx > num_unmatched
%     error('example_idx excede el número de spindles no-matching');
% end
% 
% curr_idx = unmatched_idx(example_idx);
% 
% % Ventana temporal
% t_ini = sp_start(curr_idx) - margin;
% t_fin = sp_end(curr_idx) + margin;
% t_ini = max(t_ini, 0);
% 
% idx_ini = floor(t_ini*fs) + 1;
% idx_fin = ceil(t_fin*fs);
% idx_fin = min(idx_fin, length(eeg));
% 
% t_plot   = (idx_ini:idx_fin)/fs;
% eeg_plot = eeg(idx_ini:idx_fin);
% 
% %GRAFICA
% figure; plot(t, eeg, 'k'); hold on
% 
% % Todos los spindles E1
% for i = 1:num_sp_E1
%     xline(E1_sp(i,1), 'b--', 'LineWidth', line_width);
%     xline(E1_sp(i,2), 'b--', 'LineWidth', line_width);
% end
% 
% % Todos los spindles E2
% for j = 1:num_sp_E2
%     xline(E2_sp(j,1), 'r--', 'LineWidth', line_width);
%     xline(E2_sp(j,2), 'r--', 'LineWidth', line_width);
% end
% 
% % Marcar spindle no-matching seleccionado en rojo
% % Índices del EEG que caen dentro del spindle seleccionado
% idx_sp = find(t >= sp_start(curr_idx) & t <= sp_end(curr_idx));
% 
% % Graficar sobre el EEG
% hold on
% plot(t(idx_sp), eeg(idx_sp), 'r', 'LineWidth', 2.5, 'DisplayName','Spindle seleccionado');
% 
% 
% xlabel('Tiempo (s)');
% ylabel('EEG (\muV)');
% title(sprintf('Visualización spindles | Expertos 1 y 2 | Non-matching %d', example_idx));
% 
% %Ajuste de xlim según ventana
% xlim([t_ini t_fin]);
% 
% %Leyenda personalizada con "líneas fantasma"
% h(1) = plot(NaN,NaN,'k');      % EEG
% h(2) = plot(NaN,NaN,'r');      % Spindle seleccionado
% h(3) = plot(NaN,NaN,'b--');    % E1
% h(4) = plot(NaN,NaN,'r--');    % E2
% 
% legend(h, {'EEG', 'Spindle seleccionado', 'E1', 'E2'});


%% ===== FIGURA 1: EEG con spindles =====
figure('Color','w','Position',[100 100 1200 700])

% --- Subplot 1: Experto 1 ---
subplot(2,1,1)
plot(t, eeg, 'k'); hold on
xlabel('Tiempo (s)')
ylabel('EEG (\muV)')
title('EEG con spindles anotados por Experto 1')
xlim([t(1) t(end)])

for i = 1:num_sp_E1
    idx = t >= E1_sp(i,1) & t <= E1_sp(i,2);
    plot(t(idx), eeg(idx), 'r', 'LineWidth', 1.5)
end
hold off

% --- Subplot 2: Experto 2 ---
subplot(2,1,2)
plot(t, eeg, 'k'); hold on
xlabel('Tiempo (s)')
ylabel('EEG (\muV)')
title('EEG con spindles anotados por Experto 2')
xlim([t(1) t(end)])

for j = 1:num_sp_E2
    idx = t >= E2_sp(j,1) & t <= E2_sp(j,2);
    plot(t(idx), eeg(idx), 'r', 'LineWidth', 1.5)
end
hold off

%% ===== FIGURA 2: Hipnogramas con spindles =====
figure('Color','w','Position',[100 100 1200 700])

epoch_len = 5;  % segundos por época

% --- Subplot 1: Experto 1 ---
subplot(2,1,1)
stairs(hypno_time, hypno, 'k', 'LineWidth', 1.5); hold on
xlabel('Tiempo (s)')
ylabel('Fase')
title('Hipnograma con spindles anotados por Experto 1')
xlim([t(1) t(end)])
ylim([min(hypno)-0.5 max(hypno)+0.5])

for i = 1:num_sp_E1
    ep_ini = floor(E1_sp(i,1)/epoch_len) + 1;
    ep_fin = floor(E1_sp(i,2)/epoch_len) + 1;
    ep_ini = max(ep_ini,1); ep_fin = min(ep_fin,length(hypno));
    for ep = ep_ini:ep_fin
        x1 = hypno_time(ep);
        x2 = hypno_time(ep) + epoch_len;
        y = hypno(ep);
        line([x1 x2],[y y], 'Color','r','LineWidth',3)
    end
end
hold off

% --- Subplot 2: Experto 2 ---
subplot(2,1,2)
stairs(hypno_time, hypno, 'k', 'LineWidth', 1.5); hold on
xlabel('Tiempo (s)')
ylabel('Fase')
title('Hipnograma con spindles anotados por Experto 2')
xlim([t(1) t(end)])
ylim([min(hypno)-0.5 max(hypno)+0.5])

for j = 1:num_sp_E2
    ep_ini = floor(E2_sp(j,1)/epoch_len) + 1;
    ep_fin = floor(E2_sp(j,2)/epoch_len) + 1;
    ep_ini = max(ep_ini,1); ep_fin = min(ep_fin,length(hypno));
    for ep = ep_ini:ep_fin
        x1 = hypno_time(ep);
        x2 = hypno_time(ep) + epoch_len;
        y = hypno(ep);
        line([x1 x2],[y y], 'Color','r','LineWidth',3)
    end
end
hold off

%EMD
imf_all = emd(eeg);  %devuelve matriz (num_muestras x num_imf)
num_imf = size(imf_all,2);

%FRECUENCIA INSTANTÁNEA
freq_med = zeros(num_imf,1);

for k = 1:num_imf
    h = hilbert(imf_all(:,k));     %Hilbert para analítica
    inst_phase = unwrap(angle(h));
    inst_freq = diff(inst_phase)/(2*pi) * fs;  % frecuencia instantánea en Hz
    freq_med(k) = median(inst_freq);           % mediana
end



% %GRAFICA
% figure('Color','w','Position',[100 100 800 500])
% stem(1:num_imf, freq_med, 'filled')
% xlabel('Número de IMF')
% ylabel('Frecuencia instantánea mediana (Hz)')
% title('Frecuencias medianas de las IMF del EEG')
% hold on
% 
% %Umbrales 11–16 Hz
% yline(11, 'r--', 'LineWidth', 1.5,'Label','11 Hz');
% yline(16, 'r--', 'LineWidth', 1.5,'Label','16 Hz');
% 
% xticks(1:10)
% ylim([0 max(freq_med)+5])

%% --- GRAFICA (stem, pronta per presentazione) ---

imf_idx  = (1:num_imf)';      % vettore colonna
freq_med = freq_med(:);       % vettore colonna

% Rimuovi eventuali NaN / Inf (sicurezza)
valid = isfinite(freq_med);
imf_idx = imf_idx(valid);
freq_med = freq_med(valid);

figure('Color','w','Units','pixels','Position',[100 100 1100 650]);

% Stem con linee più spesse
h = stem(imf_idx, freq_med, 'filled');
h.LineWidth = 2.5;
h.MarkerSize = 9;
h.MarkerFaceColor = [0 0.4470 0.7410];   % blu
h.Color = [0 0.4470 0.7410];
hold on
grid on
box on

% Evidenzia IMF1
if any(imf_idx == 1)
    plot(1, freq_med(imf_idx==1), 'o', ...
        'MarkerSize', 14, ...
        'LineWidth', 2.5, ...
        'MarkerFaceColor', [0.8500 0.3250 0.0980]); % arancione
end

% Linee banda spindle 11–16 Hz
yline(11, '--', 'LineWidth', 2.2, 'Label', '11 Hz', ...
    'LabelHorizontalAlignment','right', ...
    'LabelVerticalAlignment','bottom');

yline(16, '--', 'LineWidth', 2.2, 'Label', '16 Hz', ...
    'LabelHorizontalAlignment','right', ...
    'LabelVerticalAlignment','bottom');

% Testo valore sopra ogni IMF
for i = 1:length(imf_idx)
    text(imf_idx(i) + 0.12, freq_med(i), ...
        sprintf('%.2f', freq_med(i)), ...
        'HorizontalAlignment','left', ...
        'VerticalAlignment','middle', ...
        'FontSize', 14);
end

% Etichette grandi
xlabel('Número de IMF', 'FontSize', 18);
ylabel('Frecuencia instantánea mediana (Hz)', 'FontSize', 18);
title('Frecuencias instantáneas medianas de las IMF del EEG', 'FontSize', 20);

set(gca, 'FontSize', 16, 'LineWidth', 1.5);

% Limiti e ticks
xmax = min(10, max(imf_idx));
xlim([0.5 xmax+0.5]);
xticks(1:xmax);

ylim([0 max(freq_med)+3]);

% Esportazione consigliata
% exportgraphics(gcf,'IMF_median_frequency.png','Resolution',300);


%% =================================================
%  - EMD local en spindles GT (E1 ∩ E2) dentro de N2
%  - Mostrar 5 ejemplos aleatorios (5 figuras separadas)
%  - Comparar correlación (envolvente IMF vs envolvente sigma 11–16 Hz)
%% =================================================

sp_band = [11 16];      % banda sigma (spindles)
pre_win  = 3;           % segundos antes (contexto)
post_win = 3;           % segundos después
epoch_len = 5;          % hipnograma: 1 época = 5 s
n_examples = 5;         % queremos 5 spindles aleatorios
max_imf_plot = 5;       % mostrar IMF1..IMF5 (si existen)

% --- Filtrar spindles GT que caen en N2 ---
GT_n2_idx = [];

for g = 1:size(GT_sp,1)
    t_mid = mean(GT_sp(g,:));          % tiempo medio del spindle
    ep = floor(t_mid/epoch_len) + 1;   % época correspondiente

    if ep >= 1 && ep <= length(hypno) && hypno(ep) == 2
        GT_n2_idx(end+1) = g; %#ok<SAGROW>
    end
end

fprintf('\nJUSTIFICACIÓN IMF1\n');
fprintf('Spindles GT totales: %d | Spindles GT en N2: %d\n', size(GT_sp,1), numel(GT_n2_idx));

if numel(GT_n2_idx) < 1
    warning('No hay spindles GT en N2 para justificar IMF1.');
else
    % --- Elegir spindles aleatorios (reproducible) ---
    rng(7);  % semilla fija para que siempre salga lo mismo
    n_examples = min(n_examples, numel(GT_n2_idx));
    chosen = GT_n2_idx(randperm(numel(GT_n2_idx), n_examples));

    % Guardar resultados (opcional)
    best_imf = zeros(n_examples,1);
    rho_imf1 = zeros(n_examples,1);

    for ee = 1:n_examples

        g = chosen(ee);
        t0 = GT_sp(g,1);
        t1 = GT_sp(g,2);

        % Índices del spindle (en la señal completa)
        idx_sp = find(t >= t0 & t <= t1);
        if isempty(idx_sp)
            continue
        end

        % Ventana local alrededor del spindle
        win_start = max(1, idx_sp(1) - round(pre_win*fs));
        win_end   = min(length(eeg), idx_sp(end) + round(post_win*fs));

        seg   = eeg(win_start:win_end);
        t_seg = t(win_start:win_end);

        % Referencia sigma: envolvente del bandpass 11–16 en el segmento
        bp_seg = bandpass(seg, sp_band, fs);
        env_bp = abs(hilbert(bp_seg));

        % EMD local
        imf = emd(seg);
        num_imf = size(imf,2);

        % Correlaciones IMF1..IMF5 (o hasta num_imf)
        max_imf = min(max_imf_plot, num_imf);
        rho = zeros(max_imf,1);

        for ii = 1:max_imf
            env_imf = abs(hilbert(imf(:,ii)));
            rho(ii) = corr(env_imf, env_bp, 'Rows','complete');
        end

        % Guardar IMF con mayor correlación
        [~, idx_best] = max(rho);
        best_imf(ee) = idx_best;
        rho_imf1(ee) = rho(1);

        % Mostrar valores numéricos
        fprintf('\nEjemplo %d (GT #%d) | N2 | %.2f–%.2f s\n', ee, g, t0, t1);
        for ii = 1:max_imf
            fprintf('  IMF %d -> rho = %.2f\n', ii, rho(ii));
        end
        fprintf('  Mejor IMF (entre 1..%d): IMF %d\n', max_imf, idx_best);

        % --- Figura (una por ejemplo): EEG + IMF1..IMF5 ---
        figure('Color','w','Name',sprintf('Justificación IMF1 | Ejemplo %d',ee), ...
               'Position',[100 100 900 700]);

        % 1) EEG con spindle marcado
        subplot(max_imf+1,1,1)
        plot(t_seg, seg, 'k'); hold on
        plot(t(idx_sp), eeg(idx_sp), 'r', 'LineWidth', 2)
        ylabel('EEG')
        title(sprintf('Ejemplo %d | Spindle GT en N2 | %.2f–%.2f s', ee, t0, t1))
        xlim([t_seg(1) t_seg(end)])
        hold off

        % 2) IMFs
        for ii = 1:max_imf
            subplot(max_imf+1,1,ii+1)
            plot(t_seg, imf(:,ii), 'k')
            ylabel(sprintf('IMF %d', ii))
            xlim([t_seg(1) t_seg(end)])

            % Annotazione rho in titolo (breve)
            title(sprintf('rho(IMF%d, sigma env)=%.2f', ii, rho(ii)))
        end
        xlabel('Tiempo (s)')
    end

    % Resumen rápido (solo texto)
    fprintf('\nResumen (5 ejemplos aleatorios en N2):\n');
    fprintf('IMF mejor (moda): %d\n', mode(best_imf(best_imf>0)));
    fprintf('rho(IMF1) media: %.2f | mediana: %.2f\n', mean(rho_imf1(rho_imf1~=0)), median(rho_imf1(rho_imf1~=0)));
end

%Elección del patrón
patron = 21;

% Ventana temporal
% Cogemos los límites de tiempo del E1 porque es más preciso
t_pattern_start = GT_sp(patron,1); 
t_pattern_end = GT_sp(patron,2);
t_pattern_start = max(t_pattern_start, 0);

%t_pattern_start = 31.5%396.7;   % inicio en segundos
%t_pattern_end   = 31.9%397.46;  % fin en segundos

fprintf('Tiempo inicio del patrón: %.2f',t_pattern_start)
fprintf('Tiempo fin del patrón: %.2f',t_pattern_end)

%Índices de la señal EEG de la ventana patrón y el EEG cortado
idx_pattern = t >= t_pattern_start & t <= t_pattern_end;
idx_eeg_cut = t <= t_common;

%Calcular EEG, IMF y tiempo cortado
eeg_cut = eeg(idx_eeg_cut);
t_cut   = t(idx_eeg_cut);
imf_all_cut=imf_all(idx_eeg_cut,:);
imf1_cut=imf_all_cut(:,1);  %nos quedamos con la primera IMF porque la frecuencia está entre 11 y 16 Hz

%Calcular EEG, IMF y tiempo del patrón
eeg_pattern = eeg(idx_pattern);
t_pattern = t(idx_pattern);
imf_all_pattern = imf_all(idx_pattern,:);
imf1_pattern = imf_all_pattern(:,1); %nos quedamos con la primera IMF porque la frecuencia está entre 11 y 16 Hz

%Plot del patrón ---
figure
subplot(2,1,1)
plot(t_cut, eeg_cut, 'k', 'LineWidth', 1.2)
xlim([t_pattern_start-0.5 t_pattern_end+0.5])
title('EEG')
ylabel('EEG(\muV)')
subplot(2,1,2)
plot(t_cut,imf1_cut, 'k', 'LineWidth', 1.5)
hold on
plot(t_pattern, imf1_pattern, 'r', 'LineWidth', 1.5)
xlabel('Tiempo (s)')
ylabel('IMF1 (\muV)')
title('Patrón de spindle')
xlim([t_pattern_start-0.5 t_pattern_end+0.5])
legend('EEG original', 'IMF1 (patrón)')

%Preparar señal completa para correlación
pattern = imf1_pattern;       % patrón de spindle seleccionado
pattern_len = length(pattern);
corr_umbral=0.8;

%Calcular correlación normalizada
C = xcorr(imf1_cut, pattern); 

%Usar una ventana deslizante optimizada:
pattern_norm = pattern - mean(pattern);
pattern_std  = std(pattern) * sqrt(pattern_len - 1);

%Pre-calculamos sumas móviles para la desviación estándar local
local_mean = movmean(imf1_cut, [0 pattern_len-1]);
local_sq_sum = movsum(imf1_cut.^2, [0 pattern_len-1]);
local_std = sqrt(max(0, local_sq_sum - pattern_len * local_mean.^2));

%Numerador de la correlación (convolución)
corr_num = conv(imf1_cut, flipud(pattern_norm), 'valid');
corr_signal_fast = corr_num ./ (local_std(1:length(corr_num)) * pattern_std);

%Agrupamiento de detecciones (Detección de picos)
[pks, locs] = findpeaks(corr_signal_fast, 'MinPeakHeight', corr_umbral,'MinPeakDistance', pattern_len);

% Re-definir EMD_sp con eventos únicos
EMD_sp = zeros(length(locs), 2);
for i = 1:length(locs)
    EMD_sp(i,1) = t_cut(locs(i));                  % Inicio real
    EMD_sp(i,2) = t_cut(min(locs(i) + pattern_len, length(t_cut))); % Fin real
end

fprintf('Detecciones únicas encontradas: %d\n', length(locs));

%Función para evaluar coincidencias
%1. Comparar EMD vs Experto 1
[TP1, FP1, FN1, prec1, rec1,F1_1] = compare_spindle_events(E1_sp, EMD_sp);

%2. Comparar EMD vs Experto 2
[TP2, FP2, FN2, prec2, rec2,F1_2] = compare_spindle_events(E2_sp, EMD_sp);

%3. Comparar EMD con GT (E1 ∩ E2)
[TP3, FP3, FN3, prec3, rec3,F1_3] = compare_spindle_events(GT_sp, EMD_sp);

%4. Coincidencias triples (E1 ∩ E2 ∩ EMD)
overlap_fun = @(a,b) (a(1) < b(2)) && (a(2) > b(1));
triple_match = false(size(E1_sp,1),1);

for i = 1:size(E1_sp,1)
    e1 = E1_sp(i,:);
    
    % Coincide con algún E2?
    match_E2 = any(arrayfun(@(j) overlap_fun(e1, E2_sp(j,:)), 1:size(E2_sp,1)));
    
    % Coincide con algún EMD?
    match_EMD = any(arrayfun(@(j) overlap_fun(e1, EMD_sp(j,:)), 1:size(EMD_sp,1)));
    
    % Coincidencia triple
    triple_match(i) = match_E2 && match_EMD;
end

num_triple = sum(triple_match);
triple_ratio = num_triple / size(E1_sp,1);

%TABLA DE RESULTADOS
Method      = {'EMD vs Experto 1'; 'EMD vs Experto 2'; 'EMD vs GT único'};

GT_spindles = [ size(E1_sp,1); size(E2_sp,1); size(GT_sp,1) ];

EMD_spindles = repmat(size(EMD_sp,1), 3, 1);

TP = [TP1; TP2; TP3];
FP = [FP1; FP2; FP3];
FN = [FN1; FN2; FN3];

Precision = [prec1; prec2; prec3];
Recall    = [rec1;  rec2;  rec3];
F1 = [F1_1;F1_2;F1_3];

results_table = table(EMD_spindles, GT_spindles, TP, FP, FN, Precision, Recall, F1,'RowNames', Method);

disp(results_table)

function [TP, FP, FN, precision, recall,F1] = compare_spindle_events(E_sp, EMD_sp)

num_GT_sp  = size(E_sp,1);
num_EMD_sp = size(EMD_sp,1);

% --- CAMBIO CLAVE: Evaluar sobre el experto para los TP ---
matched_GT = false(num_GT_sp,1); % Cuántos del experto se detectaron
for j = 1:num_GT_sp
    gt_ini = E_sp(j,1);
    gt_fin = E_sp(j,2);
    
    for i = 1:num_EMD_sp
        det_ini = EMD_sp(i,1);
        det_fin = EMD_sp(i,2);
        
        if det_ini < gt_fin && det_fin > gt_ini
            matched_GT(j) = true; % Este spindle del experto fue hallado
            break; % Ya encontramos este, pasamos al siguiente del experto
        end
    end
end

TP = sum(matched_GT); % Verdaderos Positivos (Eventos del experto encontrados)
FN = sum(~matched_GT); % Falsos Negativos (Eventos del experto ignorados)

% --- Para los Falsos Positivos (Detecciones extra del algoritmo) ---
matched_EMD = false(num_EMD_sp,1);
for i = 1:num_EMD_sp
    det_ini = EMD_sp(i,1);
    det_fin = EMD_sp(i,2);
    
    for j = 1:num_GT_sp
        if det_ini < E_sp(j,2) && det_fin > E_sp(j,1)
            matched_EMD(i) = true;
            break;
        end
    end
end

FP = sum(~matched_EMD); % Detecciones del algoritmo que no tocan a ningún experto

precision = TP / (TP + FP + eps);
recall    = TP / (TP + FN + eps);
F1 = 2 * (precision * recall) / (precision + recall + eps);

end


