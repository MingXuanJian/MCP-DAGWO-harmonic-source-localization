function sig=fx_code_hash(root)
%FX_CODE_HASH SHA-256 over ALL computation-changing MATLAB sources and 123 data.
% The checksum covers the new frozen method, legacy baselines/feeder utilities,
% experiment drivers, orchestration, and the archived exact IEEE123 input data.
folders={fullfile(root,'01_CODE'),fullfile(root,'03_EXPERIMENTS')};
files=strings(0,1);
for i=1:numel(folders)
    D=dir(fullfile(folders{i},'**','*.m'));
    for j=1:numel(D)
        files(end+1,1)=string(fullfile(D(j).folder,D(j).name)); %#ok<AGROW>
    end
end
assert(numel(files)>=120,'Incomplete source tree.');
% Orchestration interface may affect inputs; visualization and progress cannot.
files(end+1)=string(fullfile(root,'07_RUN_SCRIPTS','run_final_project.m'));
files(end+1)=string(fullfile(root,'07_RUN_SCRIPTS','startup_final_project.m'));
data=fullfile(root,'02_NETWORK_DATA','IEEE123_Derived', ...
    'archived_equivalent_and_measurements.mat');
assert(isfile(data));files(end+1)=string(data);
files=sort(files);
md=java.security.MessageDigest.getInstance('SHA-256');
for i=1:numel(files)
    fn=char(files(i));rel=char(erase(files(i),string(root)+filesep));
    fid=fopen(fn,'rb');assert(fid>=0,'Cannot hash %s',fn);
    g=onCleanup(@()fclose(fid));
    buf=fread(fid,Inf,'*uint8');clear g;
    md.update(uint8(rel));md.update(uint8(0));md.update(buf(:));
end
raw=typecast(md.digest(),'uint8');
sig=lower(reshape(dec2hex(raw,2)',1,[]));
end
