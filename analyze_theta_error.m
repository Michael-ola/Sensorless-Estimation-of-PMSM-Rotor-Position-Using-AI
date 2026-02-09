low_thr  = 25;    % LOW band: wm <= 25 rad/s   (electrical)
high_thr = 120;   % HIGH band: wm >= 120 rad/s (electrical)



cnnVar = 'CNN_theta_err_log';
ekfVar = 'EKF_theta_err_log';
wmVar  = 'wm_log';


assert(evalin('base',sprintf('exist(''%s'',''var'')==1',cnnVar)), 'CNN theta error log not found.');
assert(evalin('base',sprintf('exist(''%s'',''var'')==1',ekfVar)), 'EKF theta error log not found.');
assert(evalin('base',sprintf('exist(''%s'',''var'')==1',wmVar)),  'wm_log not found.');

CNN_theta_err_log = evalin('base',cnnVar);
EKF_theta_err_log = evalin('base',ekfVar);
wm_log            = evalin('base',wmVar);


[t_wm, wm]      = getLog(wm_log);
[t_cnn, e_cnn]  = getLog(CNN_theta_err_log);
[t_ekf, e_ekf]  = getLog(EKF_theta_err_log);


[cnnRes, cnnTime] = computeBands(t_cnn, e_cnn, t_wm, wm, low_thr, high_thr);
[ekfRes, ekfTime] = computeBands(t_ekf, e_ekf, t_wm, wm, low_thr, high_thr);


fprintf('\n=== Theta Error Metrics (CNN vs EKF) ===\n');
fprintf('Bands (electrical speed): LOW <= %.2f rad/s | MID between | HIGH >= %.2f rad/s\n', low_thr, high_thr);

printCompareBlock('ALL ', cnnRes.ALL,  ekfRes.ALL,  cnnTime.ALL,  ekfTime.ALL);
printCompareBlock('LOW ', cnnRes.LOW,  ekfRes.LOW,  cnnTime.LOW,  ekfTime.LOW);
printCompareBlock('MID ', cnnRes.MID,  ekfRes.MID,  cnnTime.MID,  ekfTime.MID);
printCompareBlock('HIGH', cnnRes.HIGH, ekfRes.HIGH, cnnTime.HIGH, ekfTime.HIGH);


figure; hold on; grid on;
plot(t_cnn, e_cnn); plot(t_ekf, e_ekf);
yline(0,'-');
xlabel('Time (s)'); ylabel('Wrapped angle error (rad)');
legend('CNN error','EKF error');
title('Theta error (wrapped) vs time');

figure; hold on; grid on;
plot(t_wm, wm);
yline(low_thr, '--'); yline(high_thr, '--');
xlabel('Time (s)'); ylabel('Electrical speed w_m (rad/s)');
title('Electrical speed vs time (bands shown)');



function [res, time] = computeBands(t_err, err, t_wm, wm, low_thr, high_thr)
    % Align wm to error time
    wm_i = interp1(t_wm, wm, t_err, 'linear', 'extrap');

    % columns
    t   = t_err(:);
    e   = err(:);
    wmi = wm_i(:);

    valid = isfinite(t) & isfinite(e) & isfinite(wmi);
    t = t(valid); e = e(valid); wmi = wmi(valid);

    lowMask  = (wmi <= low_thr);
    highMask = (wmi >= high_thr);
    midMask  = (~lowMask & ~highMask);

    res.ALL  = metrics(e);
    res.LOW  = metrics(e(lowMask));
    res.MID  = metrics(e(midMask));
    res.HIGH = metrics(e(highMask));

    % Time (approx)
    dt = [diff(t); 0];
    time.ALL  = sum(dt);
    time.LOW  = sum(dt(lowMask));
    time.MID  = sum(dt(midMask));
    time.HIGH = sum(dt(highMask));
end

function [t, x] = getLog(sig)

    if isa(sig,'timeseries')
        t = sig.Time;
        x = sig.Data;

    elseif isstruct(sig) && isfield(sig,'time') && isfield(sig,'signals')
        t = sig.time;
        x = sig.signals.values;

    elseif isa(sig,'Simulink.SimulationData.Signal')
        v = sig.Values;
        t = v.Time;
        x = v.Data;

    else
        error('Unsupported log format.');
    end

    if ~isvector(x)
        x = squeeze(x);
    end
end

function out = metrics(e)
    if isempty(e)
        out.rmse = NaN; out.mae = NaN; out.maxAbs = NaN; out.p95Abs = NaN; out.N = 0;
        return;
    end
    e = e(:);
    out.rmse   = sqrt(mean(e.^2));
    out.mae    = mean(abs(e));
    out.maxAbs = max(abs(e));
    out.p95Abs = prctile(abs(e),95);
    out.N      = numel(e);
end

function printCompareBlock(name, cnnM, ekfM, cnnT, ekfT)
    fprintf('\n[%s]\n', name);

    fprintf('  Time (s): CNN %.4f | EKF %.4f\n', cnnT, ekfT);
    fprintf('  Samples : CNN %d   | EKF %d\n', cnnM.N, ekfM.N);

    fprintf('  RMSE    : CNN %.6f | EKF %.6f  (rad)\n', cnnM.rmse, ekfM.rmse);
    fprintf('  MAE     : CNN %.6f | EKF %.6f  (rad)\n', cnnM.mae,  ekfM.mae);
    fprintf('  Max|e|  : CNN %.6f | EKF %.6f  (rad)\n', cnnM.maxAbs, ekfM.maxAbs);
    fprintf('  95th|e| : CNN %.6f | EKF %.6f  (rad)\n', cnnM.p95Abs, ekfM.p95Abs);
end
