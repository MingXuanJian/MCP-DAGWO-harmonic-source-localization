function fx_run_stage(root,stage,net,profile)
%FX_RUN_STAGE Atomic checkpointing, strict code/experimental-protocol identity.
quick=strcmp(profile,'quick');
base=fullfile(root,'04_RESULTS',upper(profile));
out=fullfile(base,fx_stage_folder(stage),net);
rec=fullfile(out,'records');if ~isfolder(rec),mkdir(rec);end
jobs=pub_design(stage,net,quick);
nRep=30;if quick,nRep=1;end
h=fx_code_hash(root);
manifest=fullfile(base,'run_manifest.json');
if isfile(manifest)
    existing=jsondecode(fileread(manifest));
    assert(strcmp(existing.ProtocolTag,fx_protocol()) && strcmp(existing.SourceSHA256,h), ...
        'Run manifest protocol/source mismatch: use a DIFFERENT results directory.');
else
    if ~isfolder(base),mkdir(base);end
    spec=struct('ProtocolTag',fx_protocol(),'SourceSHA256',h, ...
        'Profile',profile,'FormalMeasurementRepetitions',30, ...
        'FormalNewOptimizerStartsPerTrial',30,'Selection','lowest MCP objective; one S3', ...
        'OldBaselinesUntouched',false,'BaselineChange','full-rank incremental NNLS-OMP; NN-SP explicit replacement adapter', ...
        'TimingSchema','R3.1: Runtime=Preprocess+Solver+Postprocess; Evaluation reported separately; LSR incremental only', ...
        'OutputPrecision','full double precision in MAT and CSV', ...
        'Topology','IEEE123-derived 125-bus scalar equivalent', ...
        'Methods',{{'LS','Ridge','OMP','FISTA-LASSO','Elastic-Net', ...
                    'PSO-MCP','GWO-MCP','NN-SP (optional OMP replacement)', ...
                    'MCP-DAGWO-raw','MCP-DAGWO'}});
    fid=fopen(manifest,'w');assert(fid>=0);fprintf(fid,'%s',jsonencode(spec,'PrettyPrint',true));fclose(fid);
end
fprintf('[%s/%s/%s] %d conditions * %d repeats\n',upper(profile),stage,net,numel(jobs),nRep);
for j=1:numel(jobs)
 for rep=1:nRep
    c=jobs(j);
    file=fullfile(rec,sprintf('%s_rep%03d.mat',c.Key,rep));
    if isfile(file)
        try
            old=load(file,'ProtocolTag','SourceHash','T');
            assert(isfield(old,'ProtocolTag') && strcmp(old.ProtocolTag,fx_protocol()) && ...
                isfield(old,'SourceHash') && strcmp(old.SourceHash,h) && ...
                isfield(old,'T') && istable(old.T) && all(isfinite(old.T.MSE)));
        catch e
            error('Saved checkpoint invalid / version mismatch; preserve and inspect: %s (cause: %s)',file,e.message);
        end
        continue;
    end
    fprintf('[%s][%s] condition %d/%d, rep %d/%d: M%d SNR%d K%d lambda=%g gamma=%g\n', ...
        stage,net,j,numel(jobs),rep,nRep,c.M,c.SNR,c.K,c.Lambda,c.Gamma);
    t0=tic;
    try
        [res,T,seed]=fx_trial(root,stage,net,c,rep,quick);
        elapsed=toc(t0);
        T=pub_clean_rows(T,net,c,rep);
        assert(all(isfinite(T.Precision)) && all(isfinite(T.MSE)) && all(isfinite(T.RelRes)));
        ProtocolTag=fx_protocol();SourceHash=h; %#ok<NASGU>
        tempFile=[tempname(rec) '.mat'];
        save(tempFile,'res','T','c','seed','elapsed','ProtocolTag','SourceHash','-v7.3');
        [ok,msg]=movefile(tempFile,file);
        assert(ok,'Atomic checkpoint move failed: %s',msg);
    catch e
        errorDir=fullfile(out,'errors');if ~isfolder(errorDir),mkdir(errorDir);end
        fid=fopen(fullfile(errorDir,sprintf('%s_rep%03d.txt',c.Key,rep)),'w');
        if fid>=0,fprintf(fid,'%s\n',getReport(e,'extended','hyperlinks','off'));fclose(fid);end
        rethrow(e);
    end
 end
end
% CSV always built from saved current-version records; never fabricate rows.
fx_merge_rows(out,stage,net,jobs,nRep,h);
fprintf('[%s/%s] all %d trials saved and CSVs rebuilt.\n',stage,net,numel(jobs)*nRep);
end
