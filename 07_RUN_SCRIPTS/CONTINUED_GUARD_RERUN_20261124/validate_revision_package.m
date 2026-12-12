function report=validate_revision_package()
% Meaningful package checks: original-budget replay, exact S3 delivery,
% partial-start resume, identity rejection, metrics and complete smoke.
    here=fileparts(mfilename('fullpath'));oldpath=path;oldrng=rng;
    cleanup=onCleanup(@()restore(oldpath,oldrng)); %#ok<NASGU>
    addpath(fullfile(here,'adapter'));ctx=rr_context('quick');project=ctx.project;
    auditCtx=ctx;auditCtx.output=fullfile(ctx.output,'_validation');
    nets={'IEEE33','IEEE33','IEEE69','IEEE123'};Ms=[14 20 35 55];maxerr=0;
    for ci=1:4
        file=fullfile(project,'04_RESULTS','FORMAL','01_main',nets{ci},'records', ...
            sprintf('M%03d_SNR040_K05_L01500_G04_rep001.mat',Ms(ci)));
        d=load(file,'res','c');r=d.res;c=d.c;
        state=rr_search(r.caseData,r.cfg,r.opt,c,auditCtx,nets{ci},1,true,true,1);
        expected=r.search.allRuns{1};actual=state.allRuns{1};
        assert(isequal(actual.pos,expected.pos)&&isequal(actual.curve,expected.curve)&&actual.score==expected.score);
        qr=cellfun(@(z)z.pos(:)',r.search.allRuns,'UniformOutput',false);allQ=vertcat(qr{:});
        cfg=struct('node_num',r.cfg.node_num,'fixed_nodes',r.cfg.fixed_nodes,'K_known',5,'SNR_dB',40);
        [S,I,~]=cg_refine(r.search.bestPosition,allQ,r.model,cfg,r.opt,r.caseData.line_data,r.Z_meas,r.U_meas);
        label=nets{ci};if strcmp(label,'IEEE123'),label='IEEE125';end
        ref=load(fullfile(project,'09_ALGORITHM_DEVELOPMENT','CONTINUED_GUARD_20261124','REPLAY_20261124_164303', ...
            sprintf('%s_M%d_rep001_s11.mat',label,Ms(ci))),'S','I');
        assert(isequal(S,ref.S)&&isequal(I,ref.I));maxerr=max(maxerr,norm(I-ref.I,inf));
    end
    % A two-start tiny checkpoint, truncate to one stored start and resume.
    d=load(fullfile(project,'04_RESULTS','FORMAL','01_main','IEEE33','records','M014_SNR040_K05_L01500_G04_rep001.mat'),'res','c');
    opt=d.res.opt;opt.nPop=12;opt.MaxIter=15;
    resumeCtx=auditCtx;resumeCtx.output=fullfile(auditCtx.output,'resume');
    a=rr_search(d.res.caseData,d.res.cfg,opt,d.c,resumeCtx,'IEEE33',1,true,true,2);
    partial=a;partial.complete=false;partial.allRuns=partial.allRuns(1);
    partial.solverSeconds=partial.allRuns{1}.seconds;rr_atomic(a.file,struct('state',partial));
    b=rr_search(d.res.caseData,d.res.cfg,opt,d.c,resumeCtx,'IEEE33',1,true,true,2);
    assert(isequal(a.q,b.q)&&isequal(a.bestCurve,b.bestCurve));
    assert(a.allRuns{1}.seconds==b.allRuns{1}.seconds,'First completed start reran.');
    bad=opt;bad.omegaMin=bad.omegaMin+.01;rejected=false;
    try,rr_search(d.res.caseData,d.res.cfg,bad,d.c,resumeCtx,'IEEE33',1,true,true,2);
    catch e,rejected=contains(e.message,'checkpoint mismatch');end
    assert(rejected);
    jobs=rr_jobs(ctx);metrics=0;
    for j=1:numel(jobs)
        job=jobs(j);c=job.conditions(1);file=fullfile(job.folder,'records',[c.Key '_rep001.mat']);
        saved=load(file);rr_validate_record(saved,ctx,c,1,job.net,job.stage);
        if strcmp(job.stage,'ablation')
            keys=fieldnames(saved.res.outcomes);
            for k=1:numel(keys)
                x=saved.res.outcomes.(keys{k});m=evaluate_localization(x.current,saved.res.I_true,x.support, ...
                    saved.res.cfg.source_nodes,saved.res.Z_meas,saved.res.U_meas);
                assert(abs(m.mse-x.metrics.mse)<1e-12);metrics=metrics+1;
            end
        else
            for name={'MCP_DAGWO_raw','MCP_DAGWO'}
                x=saved.res.(name{1});m=evaluate_localization(x.I_final_topK,saved.res.I_true,x.supportTopK, ...
                    saved.res.cfg.source_nodes,saved.res.Z_meas,saved.res.U_meas);
                assert(abs(m.mse-x.metricsTopK.mse)<1e-12);metrics=metrics+1;
            end
        end
    end
    report=struct('OriginalBudgetSearchReproduced',4,'ArchivedContinuedGuardExact',4,'S3MaxError',maxerr, ...
        'PartialStartResumeExact',true,'CompletedStartNotRerun',true,'ChangedOptionsRejected',true, ...
        'SmokeJobsVerified',numel(jobs),'RecomputedMetrics',metrics,'ReleaseHash',ctx.hash);
    f=fopen(fullfile(here,'validation.json'),'w','n','UTF-8');fprintf(f,'%s',jsonencode(report,PrettyPrint=true));fclose(f);
    disp(report);
end
function restore(p,r),path(p);rng(r);end
