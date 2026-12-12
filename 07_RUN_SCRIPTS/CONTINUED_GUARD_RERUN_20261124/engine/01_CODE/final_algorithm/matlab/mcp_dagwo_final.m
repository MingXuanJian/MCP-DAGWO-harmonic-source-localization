function result = mcp_dagwo_final(Z, U, lineData, K, options)
%MCP_DAGWO_FINAL Finalized harmonic-source localization algorithm.
%
% result = mcp_dagwo_final(Z, U, lineData, K, options)
%   Z: M x N complex harmonic transfer/impedance matrix (measured buses x buses)
%   U: M x 1 complex measured harmonic-voltage phasors
%   lineData: L x (>=2) feeder edges [from,to,(R,X)]
%   K: KNOWN number of active source buses (positive integer)
%   options: optional struct with SNR_dB, Seed, PopulationSize, MaxIter,
%            FixedNodes (default bus 1), ScreenEnabled (true by default)
%
% S1: V5 fixed measurement-residual-guided fitness-adaptive GWO.
% S2: ORIGINAL MCP shrinkage and elite retention (NOT ProxElite variant).
% S3: V5 topology-aware SimpleGuard local refinement plus V7 safe lower
%     bound screening of unnecessary bounded NNLS refits.
%
% The solver receives NO ground-truth source positions or injected currents.
% No certification of globally optimal or exact support recovery is claimed.
    if nargin < 5 || isempty(options), options=struct(); end
    if nargin < 4, error('Require Z, U, lineData, known source count K.'); end
    if ~isstruct(options), error('options must be a struct.'); end
    if ~ismatrix(Z) || isempty(Z) || any(~isfinite(Z(:)))
        error('Z must be a finite, non-empty M-by-N numeric matrix.');
    end
    [M,N] = size(Z);
    U=U(:);
    if numel(U)~=M || any(~isfinite(U)),error('U length must match rows of Z.');end
    if ~isscalar(K) || ~isfinite(K) || K~=round(K) || K<1
        error('K must be a positive integer (source count is assumed known).');
    end
    if ~isnumeric(lineData) || size(lineData,2)<2 || any(~isfinite(lineData(:)))
        error('lineData must have at least [from,to] columns.');
    end
    if any(lineData(:,1:2)<1 | lineData(:,1:2)>N | ...
            lineData(:,1:2)~=round(lineData(:,1:2)), 'all')
        error('lineData bus indices must be valid integers in [1,N].');
    end
    noiseDB = getOption(options,'SNR_dB',40);
    seed = getOption(options,'Seed',20261114);
    fixed = getOption(options,'FixedNodes',1);
    fixed=sort(unique(fixed(:)'));
    if any(fixed<1 | fixed>N | fixed~=round(fixed)),error('Invalid FixedNodes.');end
    if K>N-numel(fixed),error('K exceeds the number of eligible buses.');end
    if ~isscalar(noiseDB) || ~isfinite(noiseDB) || noiseDB<1 || noiseDB>80
        error('SNR_dB must be finite between 1 and 80 for current research config.');
    end
    if ~isscalar(seed)||~isfinite(seed)||seed~=round(seed)||seed<0
        error('Seed must be a nonnegative integer.');
    end
    cfg=struct('node_num',N,'fixed_nodes',fixed,'K_known',double(K),'SNR_dB',double(noiseDB));
    opt=mcp_dagwo_final_options(cfg);
    pop = getOption(options,'PopulationSize',opt.nPop);
    iter = getOption(options,'MaxIter',opt.MaxIter);
    if ~isscalar(pop)||~isfinite(pop)||pop~=round(pop)||pop<5
        error('PopulationSize must be integer >= 5.');
    end
    if ~isscalar(iter)||~isfinite(iter)||iter~=round(iter)||iter<1
        error('MaxIter must be positive integer.');
    end
    opt.nPop=double(pop);opt.MaxIter=double(iter);
    opt.v7EnableScreen=logical(getOption(options,'ScreenEnabled',true));
    model=build_real_nonnegative_model_normalized(Z,U,fixed);
    dim=model.dim;
    lb=zeros(1,dim);
    ub=opt.Imax * model.scaleVec(:)';
    qseed=max(solve_min_norm_ls(model.A,model.y)',0);
    initSeeds=[zeros(1,dim);qseed];
    fobj=@(q)mcp_hsl_objective_physical(q,model,opt);
    prior=rng;
    rngGuard=onCleanup(@()rng(prior)); %#ok<NASGU>  % restore external random stream
    rng(double(seed),'twister');
    tSearch=tic;
    [fitness,q,trace,searchDiag]=MCP_DAGWO_V2( ...
        opt.nPop,opt.MaxIter,lb,ub,dim,fobj,initSeeds,model,opt);
    searchSeconds=toc(tSearch);
    q=q(:)';
    physical=max(0,q(:)./model.scaleVec(:));
    ranking=sortrows([-physical,model.var_nodes(:)],[1,2]);
    rawSupport=sort(ranking(1:K,2)');
    tRefine=tic;
    [S,I,refineDiag]=mcp_v7_screened_refine( ...
        q,model,cfg,opt,lineData,Z,U,rawSupport);
    refineSeconds=toc(tRefine);
    result=struct();
    result.algorithm='MCP-DAGWO (V5 S1 + original S2 + V7 screened SimpleGuard S3)';
    result.selectedSupport=sort(S(:)');
    result.estimatedCurrent=I(:);  % N x 1; nonnegative REAL currents
    result.initialTopK=rawSupport;
    result.rawContinuousCurrent=q_to_full_current(q,model);
    result.optimizerObjective=fitness;
    result.normalizedVoltageResidual=norm(U-Z*I)^2/(norm(U)^2+eps);
    result.optimizerTrace=trace;
    result.optimizerDiagnostics=searchDiag;
    result.refinementDiagnostics=refineDiag;
    result.optimizerSeconds=searchSeconds;
    result.refinementSeconds=refineSeconds;
    result.totalSeconds=searchSeconds+refineSeconds;
    result.cfg=cfg;
    result.opt=opt;
    result.seed=double(seed);
    result.modelInfo=struct('measuredNodes',M,'networkNodes',N,...
        'eligibleNodes',model.var_nodes,'dim',dim);
    assert(numel(result.selectedSupport)==K);
    assert(all(I>=-1e-8) && all(I<=opt.Imax+1e-8));
    assert(refineDiag.fitCount<=refineDiag.virtualFitCount);
    assert(refineDiag.virtualFitCount<=opt.v5FitBudget);
    assert(isfinite(fitness) && all(isfinite(I)));
end

function v=getOption(o,n,default)
    if isfield(o,n)&&~isempty(o.(n)),v=o.(n);else,v=default;end
end
