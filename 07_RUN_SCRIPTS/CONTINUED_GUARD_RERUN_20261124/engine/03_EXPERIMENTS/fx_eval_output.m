function [out,timing]=fx_eval_output(name,q,cd,cfg,opt)
%FX_EVAL_OUTPUT Separate postprocessing and metric-evaluation wall time.
model=cd.model;
tPost=tic;
Ipre=q_to_full_current(q,model);
mag=abs(Ipre);mag(cfg.fixed_nodes)=-inf;
[~,ix]=sort(mag,'descend'); S=sort(ix(1:cfg.K_known));
Iest=debias_real_nonnegative_ridge(cd.Z_meas,cd.U_meas,S,cfg.node_num,opt);
postSeconds=toc(tPost);
tEval=tic;
met=evaluate_localization(Iest,cd.I_true,S,cfg.source_nodes,cd.Z_meas,cd.U_meas);
evalSeconds=toc(tEval);
out=struct('name',char(name),'q',q,'I_pre',Ipre,'supportTopK',S(:)', ...
    'I_final_topK',Iest(:),'metricsTopK',met);
timing=struct('PostprocessSeconds',postSeconds,'EvaluationSeconds',evalSeconds);
end
