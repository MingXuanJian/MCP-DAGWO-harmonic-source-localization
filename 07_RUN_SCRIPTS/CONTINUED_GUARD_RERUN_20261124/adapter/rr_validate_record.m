function rr_validate_record(d,ctx,c,rep,net,stage)
    assert(strcmp(d.SourceHash,ctx.hash)&&strcmp(d.ProtocolTag,'CG-RERUN-1.0'));
    assert(isequaln(d.c,c)&&d.rep==rep&&strcmp(d.net,net)&&strcmp(d.stage,stage));
    T=d.T;assert(istable(T)&&all(isfinite(T.MSE))&&all(isfinite(T.Precision))&&all(isfinite(T.RelRes)));
    assert(all(T.Precision>=0&T.Precision<=1)&&all(T.MSE>=0));
    assert(all(T.Rep==rep)&&all(T.Network==string(net))&&all(T.Condition==string(c.Key)));
    assert(numel(unique(T.Method))==height(T));
    switch stage
        case 'ablation',expected=["M000","M100","M010","M001","M111"];
        case 'lsr',expected=["amplitude","amp_topology","amp_topology_correlation"];
        case 'parameter',expected=["MCP-DAGWO-raw","MCP-DAGWO"];
        otherwise,expected=["LS","Ridge","OMP","FISTA-LASSO","Elastic-Net","GWO-MCP","PSO-MCP","MCP-DAGWO-raw","MCP-DAGWO"];
    end
    assert(isequal(sort(T.Method(:)),sort(expected(:))),'Missing/extra method in %s',stage);
    ix=T.TimingScope=="end_to_end_algorithm";
    assert(all(isfinite(T.RuntimeSeconds(ix)))&&all(T.RuntimeSeconds(ix)>=0));
    assert(all(abs(T.RuntimeSeconds(ix)-T.PreprocessSeconds(ix)-T.SolverSeconds(ix)-T.PostprocessSeconds(ix))<1e-8));
    assert(strcmp(d.InputHash,rr_input_hash(d.res.caseData)));
end
