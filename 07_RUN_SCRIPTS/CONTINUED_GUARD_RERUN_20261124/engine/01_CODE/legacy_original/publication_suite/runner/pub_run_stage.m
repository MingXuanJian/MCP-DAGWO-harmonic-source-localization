function pub_run_stage(stage,net,quick)
% Run original solvers with fixed predeclared cases. Each trial is checkpointed.
if nargin<3,quick=false;end
start=tic;
root=fileparts(fileparts(mfilename('fullpath')));
if quick, outRoot=fullfile(root,'publication_results','00_smoke');
else
    groups=struct('main','01_main','measurement','02_measurement','snr','03_snr', ...
        'ablation','04_ablation','parameter','05_parameter','lsr','06_lsr','sourcecount','07_sourcecount');
    outRoot=fullfile(root,'publication_results',groups.(stage));
end
outDir=fullfile(outRoot,net);
if ~exist(fullfile(outDir,'records'),'dir'),mkdir(fullfile(outDir,'records'));end
jobs=pub_design(stage,net,quick);
if quick,nRep=1;else,nRep=30;end
for j=1:numel(jobs)
    c=jobs(j);
    for rep=1:nRep
        file=fullfile(outDir,'records',sprintf('%s_rep%03d.mat',c.Key,rep));
        if isfile(file)
            S=load(file,'ProtocolTag');
            if ~isfield(S,'ProtocolTag')||~strcmp(S.ProtocolTag,'PUB_ADDON_ORIGINAL_ALGO_V1')
                error('Existing checkpoint uses a different code protocol: %s',file);
            end
            continue;
        end
        [cfg,opt]=pub_job_cfg(net,c,quick);
        seed=pub_seed(stage,net,c,rep);
        rng(seed,'twister');
        fprintf('[%s][%s] condition %d/%d rep %d/%d | M=%d SNR=%g K=%d\n', ...
            stage,net,j,numel(jobs),rep,nRep,c.M,c.SNR,c.K);
        clock0=tic;
        try
            switch stage
                case 'ablation'
                    if strcmp(net,'IEEE123')
                        stdout=evalc('res=pub_run_ablation_case123(cfg,opt);'); %#ok<NASGU>
                    else
                        stdout=evalc('res=run_ablation_case(cfg,opt);'); %#ok<NASGU>
                    end
                    T=extract_summary_table(res,stage,c.Key);
                case 'parameter'
                    stdout=evalc('res=pub_proposed_only(cfg,opt);'); %#ok<NASGU>
                    T=extract_summary_table(res,stage,c.Key);
                case 'lsr'
                    stdout=evalc('res=pub_proposed_only(cfg,opt);'); %#ok<NASGU>
                    T=pub_lsr_comparison(res,c);
                otherwise
                    if strcmp(net,'IEEE123')
                        stdout=evalc('res=pub_run_one_case123(cfg,opt);'); %#ok<NASGU>
                    else
                        stdout=evalc('res=run_one_case(cfg,opt);'); %#ok<NASGU>
                    end
                    T=extract_summary_table(res,stage,c.Key);
            end
            elapsed=toc(clock0);
            T=pub_clean_rows(T,net,c,rep);
            assert(all(isfinite(T.Precision)) && all(isfinite(T.MSE)) && all(isfinite(T.RelRes)), ...
                'Nonfinite experimental metrics');
            % All original inputs, estimated vectors, 30 starts and curves saved.
            ProtocolTag='PUB_ADDON_ORIGINAL_ALGO_V1'; %#ok<NASGU>
            save(file,'res','T','cfg','opt','c','seed','elapsed','ProtocolTag','-v7.3');
        catch err
            logDir=fullfile(outDir,'errors');if ~exist(logDir,'dir'),mkdir(logDir);end
            fid=fopen(fullfile(logDir,sprintf('%s_rep%03d.txt',c.Key,rep)),'w');
            fprintf(fid,'%s\n',getReport(err,'extended','hyperlinks','off'));fclose(fid);
            rethrow(err);
        end
    end
end
pub_merge_rows(outDir);
fprintf('[%s] %s complete in %.1f min; CSV rebuilt from saved trial records.\n',stage,net,toc(start)/60);
end
