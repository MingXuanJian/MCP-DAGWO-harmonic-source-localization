function T=verify_screening_four_cases()
%VERIFY_SCREENING_FOUR_CASES Frozen-q equivalence regression, 4 feeder cases.
% Replays V5 SimpleGuard and V7 screened S3 using SAME archived pre-search q.
% No new GWO optimization, no claimed general correctness guarantee.
    here=fileparts(mfilename('fullpath'));
    root=fileparts(here);
    addpath(genpath(root));
    names={'IEEE33_M14','IEEE33_M20','IEEE69_M35','IEEE123derived_M55'};
    out=struct('Case',{},'SameSupport',{},'SameScore',{},...
        'V5BoundedFits',{},'V7BoundedFits',{},'VirtualFits',{});
    for k=1:numel(names)
        name=names{k};
        inp=load(fullfile(here,'data',[name '_input.mat']));
        N=size(inp.Z,2);
        cfg=struct('node_num',N,'fixed_nodes',1,...
            'K_known',double(inp.K),'SNR_dB',double(inp.SNR_dB));
        opt=mcp_dagwo_final_options(cfg);
        model=build_real_nonnegative_model_normalized(inp.Z,inp.U,1);
        q=(inp.qArchivedPhysical(model.var_nodes(:)).*model.scaleVec(:))';
        x=max(0,q(:)./model.scaleVec(:));
        r=sortrows([-x,model.var_nodes(:)],[1,2]);
        S0=sort(r(1:cfg.K_known,2)');
        [S5,I5,d5]=mcp_v5_simple_refine(q,model,cfg,opt,inp.lineData,...
            inp.Z,inp.U,S0,'SimpleGuard');
        [S7,I7,d7]=mcp_v7_screened_refine(q,model,cfg,opt,inp.lineData,...
            inp.Z,inp.U,S0);
        assert(isequal(S5,S7),'V5/V7 selected support differs');
        assert(norm(I5-I7,inf)<1e-8,'V5/V7 current differs');
        assert(abs(d5.finalScore-d7.finalScore)<1e-10);
        assert(d5.fitCount==d7.virtualFitCount);
        assert(d7.fitCount<=d7.virtualFitCount);
        out(end+1)=struct('Case',string(name),'SameSupport',true,...
            'SameScore',true,'V5BoundedFits',d5.fitCount,...
            'V7BoundedFits',d7.fitCount,'VirtualFits',d7.virtualFitCount); %#ok<AGROW>
    end
    T=struct2table(out);
    disp(T);
end
