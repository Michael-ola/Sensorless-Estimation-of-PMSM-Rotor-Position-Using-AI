clear; clc; close all;

file = 'pmsm_windowed_split.mat';
assert(exist(file,'file')==2, 'File not found: %s (run make_pmsm_windowed_dataset.m first)', file);

S = load(file);


assert(isfield(S,'wm_all'), 'wm_all not found in %s. (Make sure you saved wm_all)', file);
wm_all = S.wm_all(:);


has_train = isfield(S,'wm_tr');
if has_train
    wm_tr = S.wm_tr(:);
end


wm_units = 'rad/s';   % your wm is mechanical rad/s
low_thr  = 25;        % low-speed threshold (mechanical rad/s)
high_thr = 120;       % high-speed threshold (mechanical rad/s)
numBins  = 100;       % histogram bins


fprintf('Loaded: %s\n', file);
fprintf('Total windows (wm_all): %d\n\n', numel(wm_all));


summarizeBands = @(wmv, tag) ...
    localSummarize(wmv, tag, low_thr, high_thr, wm_units);


summarizeBands(wm_all, 'ALL WINDOWS');


if has_train
    summarizeBands(wm_tr, 'TRAIN WINDOWS');
else
    fprintf('\nNOTE: wm_tr not found. Only ALL WINDOWS balance was checked.\n');
end


figure;
histogram(wm_all, numBins);
grid on;
xlabel(['\omega_m (' wm_units ')']);
ylabel('Number of windows');
title('Speed distribution (ALL windows)');


if has_train
    figure;
    histogram(wm_tr, numBins);
    grid on;
    xlabel(['\omega_m (' wm_units ')']);
    ylabel('Number of windows');
    title('Speed distribution (TRAIN windows)');
end


figure;
plot(wm_all);
grid on;
xlabel('Window index');
ylabel(['\omega_m (' wm_units ')']);
title('wm\_all over window index');


fprintf('\nRule-of-thumb interpretation:\n');
fprintf('- Aim for LOW >= 15%%, HIGH >= 15%%, MID not dominating (>60%%).\n');
fprintf('- If one band is tiny, adjust your speed-hold times or thresholds.\n');


function localSummarize(wmv, tag, low_thr, high_thr, wm_units)

N = numel(wmv);
lowMask  = (wmv <= low_thr);
highMask = (wmv >= high_thr);
midMask  = ~(lowMask | highMask);

nLow  = sum(lowMask);
nMid  = sum(midMask);
nHigh = sum(highMask);

fprintf('=== %s ===\n', tag);
fprintf('wm range: [%.4g, %.4g] %s\n', min(wmv), max(wmv), wm_units);
fprintf('LOW  (<= %g %s): %d (%.1f%%)\n', low_thr,  wm_units, nLow,  100*nLow/N);
fprintf('MID  (%g–%g %s): %d (%.1f%%)\n', low_thr, high_thr, wm_units, nMid, 100*nMid/N);
fprintf('HIGH (>= %g %s): %d (%.1f%%)\n\n', high_thr, wm_units, nHigh, 100*nHigh/N);

end
