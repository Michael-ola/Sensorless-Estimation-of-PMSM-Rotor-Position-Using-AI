assert(exist('i_alpha','var')==1, 'i_alpha not found');
assert(exist('i_beta','var')==1,  'i_beta not found');
assert(exist('v_alpha','var')==1, 'v_alpha not found');
assert(exist('v_beta','var')==1,  'v_beta not found');
assert(exist('theta','var')==1,   'theta not found');
assert(exist('wm','var')==1,      'wm (speed) not found');


X = [i_alpha, i_beta, v_alpha, v_beta];   % N x 4


p = 4;              % pole pairs
Y = p * theta;      % theta is mechanical rotor position (theta_m)

if exist('wrapToPi','file')
    Y = wrapToPi(Y);
else
    Y = mod(Y + pi, 2*pi) - pi;
end


wm = wm(:);


valid = all(isfinite(X),2) & isfinite(Y) & isfinite(wm);
X  = X(valid,:);
Y  = Y(valid,:);
wm = wm(valid,:);

save('pmsm_dataset.mat','X','Y','wm','p');

fprintf('Dataset saved:\n');
fprintf('  Samples: %d\n', size(X,1));
fprintf('  Inputs : %d\n', size(X,2));
fprintf('  Saved  : X, Y (elec angle), wm (speed), p (pole pairs)\n');
