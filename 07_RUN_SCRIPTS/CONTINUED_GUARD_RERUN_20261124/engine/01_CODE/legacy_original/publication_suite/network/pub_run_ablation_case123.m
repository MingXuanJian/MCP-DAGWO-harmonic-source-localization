% IEEE123 only: faithful copy of original core/run_ablation_case.m with case-builder adapter; no optimizer edits.
function results = pub_run_ablation_case123(cfg,opt)
%RUN_ABLATION_CASE Strategy-level ablation for MCP-DAGWO.
%
% Cumulative variants:
%   GWO-RES        : residual-only objective + standard GWO.
%   GWO-MCP        : MCP objective + standard GWO.
%   DA-GWO-MCP     : MCP objective + dynamic adaptive leadership.
%   MCP-DAGWO-raw  : MCP objective + dynamic leadership + MCP shrinkage/elite retention.
%   MCP-DAGWO      : complete method with topology-aware local support refinement.
%
% Formal paper uses only cumulative ablation variants.
% Leave-one-module variants are intentionally omitted because the local support
% refinement module can mask differences among upstream search operators.

    cfg = pub_prepare_case123(cfg);
    cfg.K_known = numel(cfg.source_nodes);

    if opt.verbose
        fprintf('\n================ MCP-DAGWO strategy ablation ================\n');
        fprintf('%s, h=%d, sources=%s, SNR=%.1f dB, M=%d\n', ...
            upper(cfg.network), cfg.h, mat2str(cfg.source_nodes), cfg.SNR_dB, numel(cfg.meas_nodes));
    end

    caseData = pub_build_case123(cfg);
    cfg = caseData.cfg;
    model = caseData.model;
    Z_meas = caseData.Z_meas;
    U_meas = caseData.U_meas;
    I_true = caseData.I_true;
    line_data = caseData.line_data;

    lb = zeros(1,model.dim);
    ub = opt.Imax * model.scaleVec(:)';

    fobjRes = @(q) residual_hsl_objective_physical(q,model,opt);
    fobjMCP = @(q) mcp_hsl_objective_physical(q,model,opt);
    repairFcn = @(q,it,MaxIt) mcp_prox_repair_physical(q,model,opt,it,MaxIt);

    q_ls = solve_min_norm_ls(model.A, model.y);
    q_ls_seed = max(q_ls(:)',0);
    initSeeds = [zeros(1,model.dim); q_ls_seed];

    ablation = struct();

    %% 1. Base GWO with residual-only objective
    [bestScore,bestPos,bestCurve] = run_best_standard_gwo(opt,lb,ub,model.dim,fobjRes,51000);
    ablation.GWO_RES = postprocess_and_evaluate('GWO-RES',bestPos,model,Z_meas,U_meas,I_true,cfg,opt);

    %% 2. MCP sparse objective only
    [bestScore,bestPos,bestCurve] = run_best_standard_gwo(opt,lb,ub,model.dim,fobjMCP,52000); %#ok<ASGLU>
    ablation.GWO_MCP = postprocess_and_evaluate('GWO-MCP',bestPos,model,Z_meas,U_meas,I_true,cfg,opt);

    %% 3. MCP objective + dynamic adaptive GWO
    [bestScore,bestPos,bestCurve,bestInfo] = run_best_da_gwo(opt,lb,ub,model.dim,fobjMCP,53000); %#ok<ASGLU>
    ablation.DA_GWO_MCP = postprocess_and_evaluate('DA-GWO-MCP',bestPos,model,Z_meas,U_meas,I_true,cfg,opt);

    %% 4. MCP-DAGWO raw: MCP + dynamic leadership + MCP shrinkage/elite retention
    [bestScore,bestPos,bestCurve,bestInfo,allRuns] = run_best_mcp_dagwo(opt,lb,ub,model.dim,fobjMCP,repairFcn,initSeeds,54000); %#ok<ASGLU>
    proposedRaw = postprocess_and_evaluate('MCP-DAGWO-raw',bestPos,model,Z_meas,U_meas,I_true,cfg,opt);

    %% 5. Complete MCP-DAGWO
    proposed = postprocess_and_evaluate_refined('MCP-DAGWO',bestPos,model,Z_meas,U_meas,I_true,cfg,opt,line_data);

    results.cfg = cfg;
    results.opt = opt;
    results.caseData = caseData;
    results.model = model;
    results.Z_meas = Z_meas;
    results.U_meas = U_meas;
    results.I_true = I_true;
    results.baseline = ablation;
    results.MCP_DAGWO_raw = proposedRaw;
    results.MCP_DAGWO = proposed;
    results.allRuns = allRuns;
    results.bestCurve = bestCurve;
end

function [bestScore,bestPos,bestCurve] = run_best_standard_gwo(opt,lb,ub,dim,fobj,seedBase)
    bestScore = inf; bestPos = []; bestCurve = [];
    for run = 1:opt.RunTimes
        rng(seedBase+run,'twister');
        [score,pos,curve] = Standard_GWO(opt.nPop,opt.MaxIter,lb,ub,dim,fobj);
        if score < bestScore
            bestScore = score; bestPos = pos; bestCurve = curve;
        end
    end
end

function [bestScore,bestPos,bestCurve,bestInfo] = run_best_da_gwo(opt,lb,ub,dim,fobj,seedBase)
    bestScore = inf; bestPos = []; bestCurve = []; bestInfo = [];
    for run = 1:opt.RunTimes
        rng(seedBase+run,'twister');
        [score,pos,curve,info] = DA_GWO(opt.nPop,opt.MaxIter,lb,ub,dim,fobj,opt);
        if score < bestScore
            bestScore = score; bestPos = pos; bestCurve = curve; bestInfo = info;
        end
    end
end

function [bestScore,bestPos,bestCurve,bestInfo,allRuns] = run_best_mcp_dagwo(opt,lb,ub,dim,fobj,repairFcn,initSeeds,seedBase)
    bestScore = inf; bestPos = []; bestCurve = []; bestInfo = [];
    allRuns = cell(opt.RunTimes,1);
    for run = 1:opt.RunTimes
        rng(seedBase+run,'twister');
        [score,pos,curve,info] = MCP_DAGWO(opt.nPop,opt.MaxIter,lb,ub,dim,fobj,repairFcn,initSeeds,opt);
        allRuns{run}.score = score; allRuns{run}.pos = pos; allRuns{run}.curve = curve; allRuns{run}.info = info;
        if score < bestScore
            bestScore = score; bestPos = pos; bestCurve = curve; bestInfo = info;
        end
    end
end
