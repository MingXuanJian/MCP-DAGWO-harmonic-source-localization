% IEEE123 only: faithful copy of original core/run_one_case.m with case-builder adapter; no optimizer edits.
function results = pub_run_one_case123(cfg,opt)
%RUN_ONE_CASE Run one harmonic source localization case.
%
% Formal method naming:
%   MCP-DAGWO-raw : proposed optimizer before topology-aware support refinement.
%   MCP-DAGWO     : final proposed method, including local support refinement.

    cfg = pub_prepare_case123(cfg);
    cfg.K_known = numel(cfg.source_nodes);

    if opt.verbose
        fprintf('\n================ MCP-DAGWO harmonic source localization ================\n');
        fprintf('%s, h=%d, sources=%s, SNR=%.1f dB, M=%d\n', ...
            upper(cfg.network), cfg.h, mat2str(cfg.source_nodes), cfg.SNR_dB, numel(cfg.meas_nodes));
    end

    caseData = pub_build_case123(cfg);
    cfg = caseData.cfg;  % normalized/validated cfg
    model = caseData.model;
    Z_meas = caseData.Z_meas;
    U_meas = caseData.U_meas;
    I_true = caseData.I_true;
    line_data = caseData.line_data;

    if opt.verbose
        fprintf('Complex measurement matrix: %d x %d; real stacked model: %d x %d\n', ...
            size(Z_meas,1), size(Z_meas,2), size(model.A,1), size(model.A,2));
        fprintf('\n================ Baseline solvers ================\n');
    end

    baseline = struct();

    q_ls = solve_min_norm_ls(model.A, model.y);
    baseline.LS = postprocess_and_evaluate('LS', q_ls, model, Z_meas, U_meas, I_true, cfg, opt);

    q_ridge = solve_ridge(model.A, model.y, 1e-4);
    baseline.Ridge = postprocess_and_evaluate('Ridge', q_ridge, model, Z_meas, U_meas, I_true, cfg, opt);

    q_omp = solve_omp_nonnegative(model.A, model.y, min(10, model.dim));
    baseline.OMP = postprocess_and_evaluate('OMP', q_omp, model, Z_meas, U_meas, I_true, cfg, opt);

    q_lasso = solve_fista_nonnegative_lasso(model.A, model.y, 0.020, 600);
    baseline.LASSO = postprocess_and_evaluate('FISTA-LASSO', q_lasso, model, Z_meas, U_meas, I_true, cfg, opt);

    q_enet = solve_fista_nonnegative_elastic_net(model.A, model.y, 0.015, 1e-3, 600);
    baseline.ElasticNet = postprocess_and_evaluate('Elastic-Net', q_enet, model, Z_meas, U_meas, I_true, cfg, opt);

    if opt.verbose
        fprintf('\n================ Metaheuristic solvers ================\n');
    end

    lb = zeros(1, model.dim);
    ub = opt.Imax * model.scaleVec(:)';
    fobj = @(q) mcp_hsl_objective_physical(q, model, opt);
    repairFcn = @(q,it,MaxIt) mcp_prox_repair_physical(q, model, opt, it, MaxIt);

    % Only weak LS information is used as an initial seed.
    % LASSO / Elastic-Net / OMP are comparison methods, not part of MCP-DAGWO.
    q_ls_seed = max(q_ls(:)', 0);
    initSeeds = [zeros(1,model.dim); q_ls_seed];

    %% Standard GWO-MCP
    bestGWO.score = inf;
    if opt.verbose, fprintf('\n----- Standard GWO with MCP objective -----\n'); end
    for run = 1:opt.RunTimes
        rng(2000+run,'twister');
        [score,pos,curve] = Standard_GWO(opt.nPop,opt.MaxIter,lb,ub,model.dim,fobj);
        if opt.verbose, fprintf('GWO run %d/%d: %.6e\n', run, opt.RunTimes, score); end
        if score < bestGWO.score
            bestGWO.score = score; bestGWO.pos = pos; bestGWO.curve = curve;
        end
    end
    baseline.StandardGWO = postprocess_and_evaluate('GWO-MCP', bestGWO.pos, model, Z_meas, U_meas, I_true, cfg, opt);

    %% PSO-MCP
    bestPSO.score = inf;
    if opt.verbose, fprintf('\n----- PSO with MCP objective -----\n'); end
    for run = 1:opt.RunTimes
        rng(3000+run,'twister');
        [score,pos,curve] = PSO_MCP(opt.nPop,opt.MaxIter,lb,ub,model.dim,fobj);
        if opt.verbose, fprintf('PSO run %d/%d: %.6e\n', run, opt.RunTimes, score); end
        if score < bestPSO.score
            bestPSO.score = score; bestPSO.pos = pos; bestPSO.curve = curve;
        end
    end
    baseline.PSO = postprocess_and_evaluate('PSO-MCP', bestPSO.pos, model, Z_meas, U_meas, I_true, cfg, opt);

    %% Proposed MCP-DAGWO
    bestMain.score = inf;
    allRuns = cell(opt.RunTimes,1);
    if opt.verbose, fprintf('\n----- Proposed MCP-DAGWO -----\n'); end
    for run = 1:opt.RunTimes
        rng(4000+run,'twister');
        [score,pos,curve,info] = MCP_DAGWO(opt.nPop,opt.MaxIter,lb,ub,model.dim,fobj,repairFcn,initSeeds,opt);
        if opt.verbose, fprintf('MCP-DAGWO run %d/%d: %.6e\n', run, opt.RunTimes, score); end
        allRuns{run}.score = score;
        allRuns{run}.pos = pos;
        allRuns{run}.curve = curve;
        allRuns{run}.info = info;
        if score < bestMain.score
            bestMain.score = score;
            bestMain.pos = pos;
            bestMain.curve = curve;
            bestMain.info = info;
        end
    end

    proposedRaw = postprocess_and_evaluate('MCP-DAGWO-raw', bestMain.pos, model, Z_meas, U_meas, I_true, cfg, opt);
    proposed = postprocess_and_evaluate_refined('MCP-DAGWO', bestMain.pos, model, Z_meas, U_meas, I_true, cfg, opt, line_data);

    if opt.doPlots
        figure('Name','MCP-DAGWO convergence');
        semilogy(bestMain.curve,'LineWidth',1.6); grid on;
        xlabel('Iteration'); ylabel('Best objective value');
        title(sprintf('Convergence curve of MCP-DAGWO (%s)', upper(cfg.network)));

        figure('Name','Estimated harmonic current magnitude');
        stem(1:cfg.node_num,abs(I_true),'filled','LineWidth',1.4); hold on;
        stem(1:cfg.node_num,abs(proposed.I_final_topK),'LineWidth',1.2); grid on;
        xlabel('Node'); ylabel('|I^{(h)}| / A');
        legend('True','MCP-DAGWO estimated');
        title(sprintf('Harmonic source localization result of MCP-DAGWO (%s)', upper(cfg.network)));
    end

    results.cfg = cfg;
    results.opt = opt;
    results.caseData = caseData;
    results.model = model;
    results.Z_meas = Z_meas;
    results.U_meas = U_meas;
    results.I_true = I_true;
    results.baseline = baseline;
    results.MCP_DAGWO_raw = proposedRaw;
    results.MCP_DAGWO = proposed;
    results.allRuns = allRuns;
    results.bestCurve = bestMain.curve;
end
