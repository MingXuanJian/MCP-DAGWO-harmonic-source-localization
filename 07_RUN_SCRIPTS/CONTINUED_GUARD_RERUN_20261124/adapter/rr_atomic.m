function rr_atomic(file,value)
    folder=fileparts(file);if ~isfolder(folder),mkdir(folder);end
    tmp=[tempname(folder) '.mat'];
    save(tmp,'-struct','value','-v7.3');
    [ok,msg]=movefile(tmp,file,'f');assert(ok,'Checkpoint rename failed: %s',msg);
end
