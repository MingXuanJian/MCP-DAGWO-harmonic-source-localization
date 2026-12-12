function meta = pub_ieee123_meta()
folder=fullfile(fileparts(mfilename('fullpath')),'..','datasets','ieee123');
f=fullfile(folder,'ieee123_equivalent.mat');
if ~isfile(f)
    error('IEEE123 not prepared. Run pub_prepare_ieee123(true) from MATLAB first. See publication_suite/datasets/ieee123/README.txt.');
end
D=load(f,'meta');meta=D.meta;
end
