function ctx=rr_context(profile)
    here=fileparts(fileparts(mfilename('fullpath')));
    project=fileparts(fileparts(here));engine=fullfile(here,'engine');
    release=jsondecode(fileread(fullfile(here,'release.json')));
    for k=1:numel(release.Files)
        f=release.Files(k);file=fullfile(here,strrep(f.Path,'/',filesep));
        assert(isfile(file),'Missing frozen dependency: %s',file);
        fid=fopen(file,'rb');bytes=fread(fid,Inf,'*uint8');fclose(fid);
        md=java.security.MessageDigest.getInstance('SHA-256');md.update(bytes);
        h=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2)',1,[]));
        assert(strcmp(h,f.SHA256),'Frozen file changed. Do not mix versions: %s',file);
    end
    assert(ismember(profile,{'formal','quick'}));
    base=fullfile(project,'04_RESULTS',[upper(profile) '_CANDIDATE']);
    output=fullfile(base,['CG_' release.ReleaseHash(1:12)]);
    ctx=struct('package',here,'engine',engine,'project',project,'output',output,'hash',release.ReleaseHash,'profile',profile);
    addpath(genpath(fullfile(engine,'01_CODE','legacy_original')));
    addpath(genpath(fullfile(engine,'01_CODE','final_algorithm','matlab')));
    addpath(fullfile(engine,'03_EXPERIMENTS'));addpath(fullfile(here,'adapter'));
    assert(startsWith(which('fx_baselines'),engine)&&startsWith(which('ma_search'),here));
    if ~isfolder(output),mkdir(output);end
    manifest=fullfile(output,'run_manifest.json');
    repetitions=30;starts=30;if strcmp(profile,'quick'),repetitions=1;starts=1;end
    spec=struct('ReleaseHash',ctx.hash,'Profile',profile,'Algorithm','V5-S1 + original-S2 + ContinuedGuard-S3', ...
        'SourcePackage',here,'Repetitions',repetitions,'StartsPerInput',starts,'QuickBudget',[1 12 15], ...
        'AblationNetworks',{{'IEEE33','IEEE69'}},'AblationArms',{{'000','100','010','001','111'}}, ...
        'OldFORMALOverwrite',false,'SearchOrigin','new computations in candidate batch; same inputs shared between stages', ...
        'NoTruthInSolver',true,'RankingIncludesRuntime',false, ...
        'Timing','compute components exclude checkpoint I/O, evaluation, and shared input preparation; shared searches retain original measured component time');
    if isfile(manifest)
        prior=jsondecode(fileread(manifest));assert(strcmp(prior.ReleaseHash,ctx.hash)&&strcmp(prior.Profile,profile));
    else
        f=fopen(manifest,'w','n','UTF-8');fprintf(f,'%s',jsonencode(spec,PrettyPrint=true));fclose(f);
        copyfile(fullfile(here,'release.json'),fullfile(output,'release.json'));
    end
end
