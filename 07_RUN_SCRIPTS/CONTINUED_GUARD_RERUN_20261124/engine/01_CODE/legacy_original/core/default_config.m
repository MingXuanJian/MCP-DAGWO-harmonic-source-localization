function [cfg,opt] = default_config(networkName)
%DEFAULT_CONFIG Default settings for MCP-DAGWO harmonic source localization.
%
% Usage:
%   [cfg,opt] = default_config();          % IEEE33 default
%   [cfg,opt] = default_config('IEEE69');  % IEEE69 extension
%
% Formal method name:
%   MCP-DAGWO = MCP-regularized Dynamic Adaptive Grey Wolf Optimizer.
%   Local support refinement is an internal module of MCP-DAGWO.

    if nargin < 1 || isempty(networkName)
        networkName = 'IEEE33';
    end
    networkName = upper(char(string(networkName)));

    cfg.network = networkName;
    cfg.networkName = networkName;
    cfg.h = 5;
    cfg.fixed_nodes = 1;
    cfg.source_current = 1 + 0j;
    cfg.SNR_dB = 40;

    switch networkName
        case 'IEEE33'
            cfg.node_num = 33;
            cfg.source_nodes = [16,18,25,31,32];
            cfg.meas_nodes = get_measurement_set(20,'IEEE33');
            cfg.measurementCountList = [20 18 16 14 12];
            cfg.sourcePool = get_source_pool('IEEE33');

            opt.refineTopCandidateCount = 14;
            opt.refineMaxCandidates = 28;
            opt.refineNeighborDepth = 1;
            opt.refineBeamCandidateLimit = 45;

        case 'IEEE69'
            cfg.node_num = 69;
            % Synthetic IEEE69 benchmark sources for scalability validation.
            cfg.source_nodes = [18,27,45,58,65];
            cfg.meas_nodes = get_measurement_set(30,'IEEE69');
            cfg.measurementCountList = [35 30 25 20 16];
            cfg.sourcePool = get_source_pool('IEEE69');

            opt.refineTopCandidateCount = 18;
            opt.refineMaxCandidates = 42;
            opt.refineNeighborDepth = 2;
            opt.refineBeamCandidateLimit = 55;

        otherwise
            error('Unsupported networkName: %s. Use IEEE33 or IEEE69.', networkName);
    end

    cfg.K_known = numel(cfg.source_nodes);

    %% Optimizer settings
    opt.nPop = 90;
    opt.MaxIter = 600;
    opt.RunTimes = 30;
    opt.Imax = 2.5;

    if strcmpi(networkName,'IEEE69')
        opt.nPop = 110;
        opt.MaxIter = 750;
    end

    %% MCP objective parameters
    opt.lambdaMCP = 0.015;
    opt.gammaMCP  = 4.0;
    opt.wResidual = 1.0;
    opt.wMCP      = 0.45;
    opt.wL2       = 1e-7;

    %% MCP proximal shrinkage parameters
    opt.proxLambda0 = 0.015;
    opt.proxLambdaFinal = 0.003;
    opt.maxSupport = max(12, 2*cfg.K_known + 2);

    %% Dynamic adaptive weight parameters
    opt.omegaMin = 0.35;
    opt.omegaMax = 1.25;

    %% Post-processing settings
    opt.finalThreshold = 0.05;
    opt.debiasRidgeAlpha = 1e-5;

    %% Local support refinement settings
    opt.refineMaxCombinations = 250000;
    opt.refineBeamWidth = 300;
    opt.refineLocalSwapPasses = 6;
    opt.refineCondPenalty = 0.0;
    opt.refineIncludeMeasurementNeighbors = true;

    %% Output control
    opt.doPlots = true;
    opt.verbose = true;
end
