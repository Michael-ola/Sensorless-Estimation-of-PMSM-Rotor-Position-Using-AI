clear; clc;


load('pmsm_windowed_split.mat','Xtr','Ytr','Xva','Yva','W','mu','sig');


Ntr = size(Xtr,3);
Nva = size(Xva,3);

XTrain = cell(Ntr,1);
for k=1:Ntr
    XTrain{k} = squeeze(Xtr(:,:,k));   % 4 x W
end
YTrain = Ytr;

XVal = cell(Nva,1);
for k=1:Nva
    XVal{k} = squeeze(Xva(:,:,k));     % 4 x W
end
YVal = Yva;

layers = [
    sequenceInputLayer(4,"Name","in")

    convolution1dLayer(5,32,"Padding","same","Name","conv1")
    batchNormalizationLayer("Name","bn1")
    reluLayer("Name","relu1")

    convolution1dLayer(5,64,"Padding","same","Name","conv2")
    batchNormalizationLayer("Name","bn2")
    reluLayer("Name","relu2")

    globalAveragePooling1dLayer("Name","gap")

    fullyConnectedLayer(64,"Name","fc1")
    reluLayer("Name","relu3")
    dropoutLayer(0.2,"Name","drop")

    fullyConnectedLayer(2,"Name","fc_out")
    regressionLayer("Name","reg")
];


opts = trainingOptions("adam", ...
    "MaxEpochs", 20, ...
    "MiniBatchSize", 256, ...
    "InitialLearnRate", 1e-3, ...
    "LearnRateSchedule","piecewise", ...
    "LearnRateDropPeriod", 10, ...   % drop after epoch 10
    "LearnRateDropFactor", 0.3, ...  % 1e-3 -> 3e-4
    "Shuffle","every-epoch", ...
    "ValidationData",{XVal,YVal}, ...
    "ValidationFrequency", 200, ...
    "ValidationPatience", 4, ...     
    "Plots","training-progress", ...
    "Verbose", true);

net = trainNetwork(XTrain, YTrain, layers, opts);

save('trained_theta_cnn.mat','net','mu','sig','W');
disp('Saved trained_theta_cnn.mat');
