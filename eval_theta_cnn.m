clear; clc;

load('trained_theta_cnn.mat','net');
load('pmsm_windowed_split.mat','Xall','Yall','wm_all','W','p');


wm_units = 'rad/s';


low_thr  = 25;        % LOW speed band  (<= 25 rad/s)
high_thr = 120;       % HIGH speed band (>= 120 rad/s)

miniBatchPred = 256;


ds_band = 20;         % decimate factor for band plots


Nall = size(Xall,3);
XTest = cell(Nall,1);
for k = 1:Nall
    XTest{k} = squeeze(Xall(:,:,k));   % 4 x W
end

% Predict [sin,cos]
Yhat_sc = predict(net, XTest, "MiniBatchSize", miniBatchPred);

% True theta_e from stored [sin,cos]
theta_true = atan2(Yall(:,1), Yall(:,2));
theta_hat  = atan2(Yhat_sc(:,1), Yhat_sc(:,2));

% Wrapped error
if exist('wrapToPi','file')
    err = wrapToPi(theta_hat - theta_true);
else
    err = mod((theta_hat - theta_true) + pi, 2*pi) - pi;
end


wmv = wm_all(:);
lowMask  = (wmv <= low_thr);
highMask = (wmv >= high_thr);
midMask  = (wmv > low_thr) & (wmv < high_thr);


rmse_all = sqrt(mean(err.^2));
mae_all  = mean(abs(err));

% Metrics (LOW)
if any(lowMask)
    rmse_low = sqrt(mean(err(lowMask).^2));
    mae_low  = mean(abs(err(lowMask)));
else
    rmse_low = NaN; mae_low = NaN;
end

% Metrics (MID)
if any(midMask)
    rmse_mid = sqrt(mean(err(midMask).^2));
    mae_mid  = mean(abs(err(midMask)));
else
    rmse_mid = NaN; mae_mid = NaN;
end

% Metrics (HIGH)
if any(highMask)
    rmse_high = sqrt(mean(err(highMask).^2));
    mae_high  = mean(abs(err(highMask)));
else
    rmse_high = NaN; mae_high = NaN;
end

fprintf('CNN Angle Error Metrics (rad) — ALL WINDOWS\n');
fprintf('ALL : RMSE=%.4f, MAE=%.4f\n', rmse_all, mae_all);
fprintf('LOW : RMSE=%.4f, MAE=%.4f   (wm<=%g %s) | samples=%d\n', ...
    rmse_low, mae_low, low_thr, wm_units, sum(lowMask));
fprintf('MID : RMSE=%.4f, MAE=%.4f   (%g < wm < %g %s) | samples=%d\n', ...
    rmse_mid, mae_mid, low_thr, high_thr, wm_units, sum(midMask));
fprintf('HIGH: RMSE=%.4f, MAE=%.4f   (wm>=%g %s) | samples=%d\n', ...
    rmse_high, mae_high, high_thr, wm_units, sum(highMask));


t = (1:Nall)'; % window index

figure; plot(t, theta_true, 'b', t, theta_hat, 'r--'); grid on;
legend('Real Position','Estimated Position');
title('CNN (ALL): Estimated position vs real position');

figure; plot(t, wmv); grid on;
title('Speed w_m (ALL, aligned with CNN output)'); xlabel('Window index'); ylabel(wm_units);

figure; plot(t, err); grid on;
title('CNN (ALL): Wrapped angle error (rad)'); xlabel('Window index'); ylabel('rad');

figure; hold on; grid on;
if any(lowMask)
    plot(t(lowMask),  abs(err(lowMask)), '.', 'DisplayName','LOW');
end
if any(midMask)
    plot(t(midMask), abs(err(midMask)), '.', 'DisplayName','MID');
end
if any(highMask)
    plot(t(highMask), abs(err(highMask)), '.', 'DisplayName','HIGH');
end
legend; title('|Error| for Low vs Mid vs High Speed (ALL windows)');
xlabel('Window index'); ylabel('|rad|');


ds = 20;                          % plot every 20th window
td = t(1:ds:end);
theta_true_d = theta_true(1:ds:end);
theta_hat_d  = theta_hat(1:ds:end);

figure; hold on; grid on;
h1 = plot(td, theta_true_d, 'b', 'LineWidth', 1.2);
h2 = plot(td, theta_hat_d,  'r--', 'LineWidth', 0.8);


try
    h2.Color(4) = 0.5;   
catch

end

legend('Real Position','Estimated Position');
title('CNN (Decimated + Transparent): Estimated vs Real Position');
xlabel('Window index');
ylabel('Electrical angle (rad)');


get_decimated_idx = @(mask, dsf) find(mask);  % returns indices of that band


% ---------------- LOW band plots ----------------
if any(lowMask)
    idxL = find(lowMask);
    idxL = idxL(1:ds_band:end);

    figure; plot(t(idxL), theta_true(idxL), 'b', t(idxL), theta_hat(idxL), 'r--'); grid on;
    legend('Real Position','Estimated Position');
    title(sprintf('CNN (LOW): Estimated vs Real (wm <= %g %s)', low_thr, wm_units));
    xlabel('Window index'); ylabel('Electrical angle (rad)');

    figure; plot(t(idxL), err(idxL)); grid on;
    title(sprintf('CNN (LOW): Wrapped angle error (wm <= %g %s)', low_thr, wm_units));
    xlabel('Window index'); ylabel('rad');

    figure; plot(t(idxL), wmv(idxL)); grid on;
    title(sprintf('Speed w_m (LOW band samples shown)'));
    xlabel('Window index'); ylabel(wm_units);
end

% ===== EXTRA: zoomed plot for the FIRST LOW-SPEED SECTION (horizontally stretched) =====
if any(lowMask)
    idxLow = find(lowMask);

    % Find first contiguous run in lowMask (first low-speed section)
    d = diff(idxLow);
    breakPos = find(d > 1, 1, 'first');   % where contiguity breaks
    if isempty(breakPos)
        idxRun = idxLow;                 % only one run
    else
        idxRun = idxLow(1:breakPos);     % first run only
    end

    % Optional: keep it readable by decimating within that run
    ds_zoom = 1;          % set 5/10 if still dense
    idxRun = idxRun(1:ds_zoom:end);

    % Plot (this will be much more visible)
    figure; hold on; grid on;
    plot(t(idxRun), theta_true(idxRun), 'b', 'LineWidth', 1.2);
    plot(t(idxRun), theta_hat(idxRun),  'r--', 'LineWidth', 1.0);
    legend('Real Position','Estimated Position');
    title('CNN: Estimated vs Real');
    xlabel('Window index'); ylabel('Electrical angle (rad)');

    % Force x-axis to this section only (this is the "horizontal stretch")
    xlim([t(idxRun(1)) t(idxRun(end))]);

    % (Optional) make the figure physically wider too
    set(gcf,'Position',[100 100 1400 450]);
end

% ---------------- MID band plots ----------------
if any(midMask)
    idxM = find(midMask);
    idxM = idxM(1:ds_band:end);

    figure; plot(t(idxM), theta_true(idxM), 'b', t(idxM), theta_hat(idxM), 'r--'); grid on;
    legend('Real Position','Estimated Position');
    title(sprintf('CNN (MID): Estimated vs Real (%g < wm < %g %s)', low_thr, high_thr, wm_units));
    xlabel('Window index'); ylabel('Electrical angle (rad)');

    figure; plot(t(idxM), err(idxM)); grid on;
    title(sprintf('CNN (MID): Wrapped angle error (%g < wm < %g %s)', low_thr, high_thr, wm_units));
    xlabel('Window index'); ylabel('rad');

    figure; plot(t(idxM), wmv(idxM)); grid on;
    title(sprintf('Speed w_m (MID band samples shown)'));
    xlabel('Window index'); ylabel(wm_units);
end

% ---------------- HIGH band plots ----------------
if any(highMask)
    idxH = find(highMask);
    idxH = idxH(1:ds_band:end);

    figure; plot(t(idxH), theta_true(idxH), 'b', t(idxH), theta_hat(idxH), 'r--'); grid on;
    legend('Real Position','Estimated Position');
    title(sprintf('CNN (HIGH): Estimated vs Real (wm >= %g %s)', high_thr, wm_units));
    xlabel('Window index'); ylabel('Electrical angle (rad)');

    figure; plot(t(idxH), err(idxH)); grid on;
    title(sprintf('CNN (HIGH): Wrapped angle error (wm >= %g %s)', high_thr, wm_units));
    xlabel('Window index'); ylabel('rad');

    figure; plot(t(idxH), wmv(idxH)); grid on;
    title(sprintf('Speed w_m (HIGH band samples shown)'));
    xlabel('Window index'); ylabel(wm_units);
end
