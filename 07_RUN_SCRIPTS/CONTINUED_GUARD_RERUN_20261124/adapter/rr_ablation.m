function [res,T,seed]=rr_ablation(root,net,c,rep,quick,ctx)
% Five-arm component comparison, not a complete factorial interaction study.
    clock=tic;[cd,cfg,~]=fx_network_case(root,net,c,rep);shared=toc(clock);
    seed=fx_input_seed(net,c.M,c.SNR,c.K,rep);
    pre=tic;subcfg=struct('node_num',cfg.node_num,'fixed_nodes',cfg.fixed_nodes,'K_known',cfg.K_known,'SNR_dB',c.SNR);
    opt=mcp_dagwo_final_options(subcfg);starts=30;
    if quick,opt.nPop=12;opt.MaxIter=15;starts=1;end
    optionSeconds=toc(pre);
    states=struct();up=[0 0;1 0;0 1;1 1];
    for j=1:4
        key=sprintf('B%d%d',up(j,:));
        states.(key)=rr_search(cd,cfg,opt,c,ctx,net,rep,up(j,1),up(j,2),starts);
    end
    first=states.B00;keys=fieldnames(states);
    for j=2:4
        for k=1:starts
            assert(strcmp(first.allRuns{k}.info.initialPopulationHash,states.(keys{j}).allRuns{k}.info.initialPopulationHash));
        end
    end
    arms={'000','100','010','001','111'};rows={};outcomes=struct();
    for j=1:5
        arm=arms{j};flags=double(arm)-double('0');st=states.(['B' arm(1:2)]);q=st.q;
        pre=tic;phy=max(0,q(:)./cd.model.scaleVec(:));ranking=sortrows([-phy,cd.model.var_nodes(:)],[1 2]);
        S0=sort(ranking(1:cfg.K_known,2)');I0=mcp_v2_nnls_ridge(cd.Z_meas,cd.U_meas,S0,cfg.node_num,opt);post=toc(pre);
        refine=0;dg=struct();S=S0;I=I0;
        if flags(3)
            qr=cellfun(@(z)z.pos(:)',st.allRuns,'UniformOutput',false);allQ=vertcat(qr{:});
            clock=tic;[S,I,dg]=cg_refine(q,allQ,cd.model,subcfg,opt,cd.line_data,cd.Z_meas,cd.U_meas);refine=toc(clock);
        end
        assert(numel(unique(S))==cfg.K_known&&all(I>=-1e-10)&&all(I<=opt.Imax+1e-10));
        clock=tic;met=evaluate_localization(I,cd.I_true,S,cfg.source_nodes,cd.Z_meas,cd.U_meas);ev=toc(clock);
        row=struct('Method',string(['M' arm]),'Precision',met.precision,'MSE',met.mse,'RelRes',met.relRes, ...
            'TP',met.TP,'FP',met.FP,'FN',met.FN,'SharedInputPreparationSeconds',shared, ...
            'PreprocessSeconds',optionSeconds+st.preprocessSeconds,'SolverSeconds',st.solverSeconds,'PostprocessSeconds',post+refine, ...
            'EvaluationSeconds',ev,'RuntimeSeconds',optionSeconds+st.preprocessSeconds+st.solverSeconds+post+refine, ...
            'SearchSeconds',st.solverSeconds,'RefinementSeconds',refine,'PolicyIncrementalSeconds',NaN, ...
            'NumStarts',starts,'TimingScope',"end_to_end_algorithm");
        rows{j}=row;
        outcomes.(['M' arm])=struct('support',S,'current',I,'metrics',met,'initialSupport',S0,'rawCurrent',I0, ...
            'rawMetrics',evaluate_localization(I0,cd.I_true,S0,cfg.source_nodes,cd.Z_meas,cd.U_meas), ...
            'refineInfo',dg,'searchCheckpoint',st.file);
    end
    T=struct2table(vertcat(rows{:}));
    res=struct('cfg',cfg,'opt',opt,'caseData',cd,'model',cd.model,'Z_meas',cd.Z_meas,'U_meas',cd.U_meas, ...
        'I_true',cd.I_true,'outcomes',outcomes,'inputSeed',seed,'arms',{arms}, ...
        'algorithmVersion','ContinuedGuard; original S1/S2; five-arm component comparison');
end
