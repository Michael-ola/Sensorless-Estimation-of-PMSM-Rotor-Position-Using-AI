clear; clc;

load('pmsm_dataset.mat','X','Y','wm','p');  


W = 50;                  
stride = 80;             

trainFrac = 0.7;
valFrac   = 0.1;         


low_thr  = 25;           % LOW  <= 25
high_thr = 120;          % HIGH >= 120


train_target_low  = 0.35;
train_target_mid  = 0.30;
train_target_high = 0.35;


val_target_low  = train_target_low;
val_target_mid  = train_target_mid;
val_target_high = train_target_high;

test_target_low  = train_target_low;
test_target_mid  = train_target_mid;
test_target_high = train_target_high;

rngSeed = 42;            



N = size(X,1);
numWin = floor((N - W)/stride) + 1;

Xw  = zeros(4, W, numWin, 'single');  % 4 x W x numWin
Yw  = zeros(numWin, 2, 'single');     % [sin, cos]
wmw = zeros(numWin, 1, 'single');     % speed aligned with label

idx = 0;
for s = 1:stride:(N - W + 1)
    idx = idx + 1;
    seg = X(s:s+W-1, :).';      % 4 x W
    theta_e = Y(s+W-1);         % label at end of window

    Xw(:,:,idx) = single(seg);
    Yw(idx,:)   = single([sin(theta_e), cos(theta_e)]);
    wmw(idx)    = single(wm(s+W-1));
end


Xall   = Xw;        % 4 x W x Nw
Yall   = Yw;        % Nw x 2
wm_all = wmw;       % Nw x 1

Nw = size(Xw,3);
allIdx = (1:Nw)';


wmv = wmw(:);

lowIdxAll  = find(wmv <= low_thr);
midIdxAll  = find(wmv > low_thr & wmv < high_thr);
highIdxAll = find(wmv >= high_thr);

if isempty(lowIdxAll) || isempty(midIdxAll) || isempty(highIdxAll)
    warning('One or more speed bands are empty. Adjust low_thr/high_thr or your signal editor.');
end


function [trB, vaB, teB] = split_band(idxList, trainFrac, valFrac)
    idxList = idxList(:);                 
    nb = numel(idxList);
    nTr = floor(trainFrac * nb);
    nVa = floor(valFrac   * nb);
    nTe = nb - nTr - nVa;

    trB = idxList(1:nTr);
    vaB = idxList(nTr+1 : nTr+nVa);
    teB = idxList(nTr+nVa+1 : end);

    
    if nTr < 0 || nVa < 0 || nTe < 0
        error('Invalid band split sizes. Check trainFrac/valFrac.');
    end
end

[lowTrBase,  lowVaBase,  lowTeBase]  = split_band(lowIdxAll,  trainFrac, valFrac);
[midTrBase,  midVaBase,  midTeBase]  = split_band(midIdxAll,  trainFrac, valFrac);
[highTrBase, highVaBase, highTeBase] = split_band(highIdxAll, trainFrac, valFrac);


trainBaseIdx = [lowTrBase;  midTrBase;  highTrBase];
valBaseIdx   = [lowVaBase;  midVaBase;  highVaBase];
testBaseIdx  = [lowTeBase;  midTeBase;  highTeBase];


valIdx_time  = sort(valBaseIdx);
testIdx_time = sort(testBaseIdx);


rng(rngSeed);

lowBase  = lowTrBase;
midBase  = midTrBase;
highBase = highTrBase;

if isempty(lowBase) || isempty(midBase) || isempty(highBase)
    warning('One or more TRAIN band pools are empty. Balancing may fail or use replacement heavily.');
end


nTrainTarget = numel(trainBaseIdx);

nLowT  = round(train_target_low  * nTrainTarget);
nMidT  = round(train_target_mid  * nTrainTarget);
nHighT = nTrainTarget - nLowT - nMidT;  


function out = get_samples(idxList, n)
    idxList = idxList(:);
    if isempty(idxList)
        error('A required speed band pool is empty. Adjust thresholds or signal.');
    end
    if n <= 0
        out = idxList([]); % empty
        return;
    end
    if numel(idxList) >= n
        out = idxList(randperm(numel(idxList), n));
    else
        out = idxList(randi(numel(idxList), [n,1]));  
    end
end


trainIdx = [
    get_samples(lowBase,  nLowT);
    get_samples(midBase,  nMidT);
    get_samples(highBase, nHighT)
];


trainIdx = trainIdx(randperm(numel(trainIdx)));


nValTarget  = numel(valIdx_time);
nTestTarget = numel(testIdx_time);


lowVaPool  = lowVaBase;  midVaPool  = midVaBase;  highVaPool  = highVaBase;
lowTePool  = lowTeBase;  midTePool  = midTeBase;  highTePool  = highTeBase;


nLowV  = round(val_target_low  * nValTarget);
nMidV  = round(val_target_mid  * nValTarget);
nHighV = nValTarget - nLowV - nMidV;

nLowE  = round(test_target_low  * nTestTarget);
nMidE  = round(test_target_mid  * nTestTarget);
nHighE = nTestTarget - nLowE - nMidE;


valIdx = [
    get_samples(lowVaPool,  nLowV);
    get_samples(midVaPool,  nMidV);
    get_samples(highVaPool, nHighV)
];
testIdx = [
    get_samples(lowTePool,  nLowE);
    get_samples(midTePool,  nMidE);
    get_samples(highTePool, nHighE)
];

valIdx  = sort(valIdx);
testIdx = sort(testIdx);


Xtr = Xw(:,:,trainIdx);  Ytr = Yw(trainIdx,:);
Xva = Xw(:,:,valIdx);    Yva = Yw(valIdx,:);
Xte = Xw(:,:,testIdx);   Yte = Yw(testIdx,:);

wm_tr = wmw(trainIdx);
wm_va = wmw(valIdx);
wm_te = wmw(testIdx);


Xtr2 = reshape(Xtr, 4, []);
mu  = mean(Xtr2, 2);
sig = std(Xtr2, 0, 2) + 1e-8;

for k = 1:size(Xtr,3),  Xtr(:,:,k)  = (Xtr(:,:,k)  - mu) ./ sig; end
for k = 1:size(Xva,3),  Xva(:,:,k)  = (Xva(:,:,k)  - mu) ./ sig; end
for k = 1:size(Xte,3),  Xte(:,:,k)  = (Xte(:,:,k)  - mu) ./ sig; end
for k = 1:size(Xall,3), Xall(:,:,k) = (Xall(:,:,k) - mu) ./ sig; end

save('pmsm_windowed_split.mat', ...
    'Xall','Yall','wm_all', ...
    'Xtr','Ytr','wm_tr', ...
    'Xva','Yva','wm_va', ...
    'Xte','Yte','wm_te', ...
    'W','stride','mu','sig','p', ...
    'low_thr','high_thr','rngSeed', ...
    'trainIdx','valIdx','testIdx', ...
    'trainFrac','valFrac', ...
    'train_target_low','train_target_mid','train_target_high', ...
    'val_target_low','val_target_mid','val_target_high', ...
    'test_target_low','test_target_mid','test_target_high');

fprintf('Saved pmsm_windowed_split.mat\n');
fprintf('Train/Val/Test windows: %d / %d / %d\n', size(Xtr,3), size(Xva,3), size(Xte,3));
fprintf('All windows saved: %d\n', size(Xall,3));


band_counts = @(w) [ ...
    sum(w <= low_thr), ...
    sum(w > low_thr & w < high_thr), ...
    sum(w >= high_thr) ...
];

pct3 = @(c) 100*c/sum(c);

cAll = band_counts(wmw);
cTr  = band_counts(wm_tr);
cVa  = band_counts(wm_va);
cTe  = band_counts(wm_te);

fprintf('\n=== BAND COUNTS (ALL windows) ===\n');
fprintf('LOW/MID/HIGH = %d / %d / %d  (%.1f%% / %.1f%% / %.1f%%)\n', ...
    cAll(1), cAll(2), cAll(3), pct3(cAll));

fprintf('\n=== BAND COUNTS (TRAIN windows: balanced) ===\n');
fprintf('LOW/MID/HIGH = %d / %d / %d  (%.1f%% / %.1f%% / %.1f%%)\n', ...
    cTr(1), cTr(2), cTr(3), pct3(cTr));

fprintf('\n=== BAND COUNTS (VAL windows: stratified + time-ordered) ===\n');
fprintf('LOW/MID/HIGH = %d / %d / %d  (%.1f%% / %.1f%% / %.1f%%)\n', ...
    cVa(1), cVa(2), cVa(3), pct3(cVa));

fprintf('\n=== BAND COUNTS (TEST windows: stratified + time-ordered) ===\n');
fprintf('LOW/MID/HIGH = %d / %d / %d  (%.1f%% / %.1f%% / %.1f%%)\n', ...
    cTe(1), cTe(2), cTe(3), pct3(cTe));
