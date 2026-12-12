function meta = pub_prepare_ieee123(downloadIfMissing)
% PUB_PREPARE_IEEE123 Build a documented single-phase feeder equivalent
% from the published IEEE 123-node OpenDSS source files. No invented branch
% parameters: each phase-aggregated series R/X comes from source LineCodes.
% IMPORTANT: this is not the full unbalanced three-phase OpenDSS model.
% Normally open ties are excluded. Ideal regulator intermediate nodes (9r,
% 25r, 150r, 160r, etc.) are contracted; tap actions/mutual impedance,
% capacitors and downstream LV transformer are outside this equivalent.
if nargin<1, downloadIfMissing=true; end
here=fileparts(mfilename('fullpath'));
datadir=fullfile(here,'..','datasets','ieee123');
if ~exist(datadir,'dir'), mkdir(datadir); end
base='https://raw.githubusercontent.com/tshort/OpenDSS/master/Distrib/IEEETestCases/123Bus/';
target={'IEEE123Master.dss','IEEELineCodes.DSS'};
for k=1:numel(target)
    f=fullfile(datadir,target{k});
    if ~isfile(f) && downloadIfMissing
        fprintf('[IEEE123] Downloading official source: %s\n',target{k});
        try
            opts=weboptions('Timeout',50);
            try
                websave(f,[base target{k}],opts);
            catch primaryError
                if k~=2,rethrow(primaryError);end
                % OpenDSS also distributes the shared 123 feeder linecodes
                % in the 34Bus example, explicitly marked for 123Bus use.
                alternate=['https://raw.githubusercontent.com/tshort/OpenDSS/master/Distrib/IEEETestCases/34Bus/' target{k}];
                websave(f,alternate,opts);
            end
        catch err
            error('IEEE123 source unavailable: %s. See source URLs in datasets/ieee123/README.txt; save the original file to %s. Original error: %s',target{k},datadir,err.message);
        end
    end
    assert(isfile(f),'Missing IEEE123 source file: %s',f);
end
codes=pub_parse_linecodes(fullfile(datadir,target{2}));
[raw,rawNodes]=pub_parse_master(fullfile(datadir,target{1}),codes);
assert(size(raw,1)>100,'IEEE123 branch parsing incomplete: %d branches',size(raw,1));
nodeLabels=sort(unique(rawNodes(:)));
% Root first, other numeric labels in natural order. Keep actual bus labels.
rootLabel="150";
if ~any(nodeLabels==rootLabel)
    error('IEEE123 source bus 150 missing from parsed feeder. Check source files.');
end
numerical=str2double(nodeLabels);
[~,order]=sortrows([isnan(numerical),numerical], [1 2]);
nodeLabels=nodeLabels(order);
nodeLabels=[rootLabel;nodeLabels(nodeLabels~=rootLabel)];
[tf1,first]=ismember(raw(:,1),nodeLabels); [tf2,second]=ismember(raw(:,2),nodeLabels);
assert(all(tf1&tf2),'Bus-label indexing error');
edgeFrom=first(:); edgeTo=second(:);
valid=edgeFrom~=edgeTo;
edgeFrom=edgeFrom(valid);edgeTo=edgeTo(valid);R=str2double(raw(valid,3));X=str2double(raw(valid,4));
N=numel(nodeLabels);
G=graph(edgeFrom,edgeTo,[],N);
assert(max(conncomp(G))==1,'IEEE123 imported graph is disconnected (nodes=%d, edges=%d). Do not silently fabricate connectors.',N,numedges(G));
assert(numedges(G)==N-1,'IEEE123 imported graph has cycles/parallel edges (nodes=%d, edges=%d). Check switch states before using.',N,numedges(G));
assert(N>=110 && N<=140,'Unexpected IEEE123 equivalent bus count (%d); inspect converter.',N);
assert(all(isfinite(R))&&all(R>0)&&all(isfinite(X)),'IEEE123 invalid line impedance');
line_data=[edgeFrom edgeTo R(:) X(:)];
meta=struct('benchmark','IEEE123','modelClass','Single-phase series-impedance equivalent derived from IEEE 123-bus OpenDSS feeder', ...
    'nodeCount',N,'busLabels',nodeLabels,'lineData',line_data,'root',1, ...
    'eligibleBusIndices',find(isfinite(str2double(nodeLabels)) & str2double(nodeLabels)>=1 & str2double(nodeLabels)<=114), ...
    'originalMaster',target{1},'originalLineCodes',target{2}, ...
    'sourceURL',base,'conversion','Phase-diagonal-mean R/X; regulators contracted; open switches excluded; no shunt, mutual coupling, regulator tap or LV transformer model');
save(fullfile(datadir,'ieee123_equivalent.mat'),'meta','-v7');
T=table((1:N)',nodeLabels,'VariableNames',{'InternalIndex','OriginalBusLabel'});
writetable(T,fullfile(datadir,'bus_map.csv'));
fid=fopen(fullfile(datadir,'conversion_details.txt'),'w');
fprintf(fid,'IEEE 123 feeder-derived single-phase series-impedance equivalent\n');
fprintf(fid,'Source: %s\nNodes: %d, branches: %d. This is NOT the 3-phase unbalanced IEEE 123 feeder.\n',base,N,size(line_data,1));
fprintf(fid,'LineCode diagonal-average self-impedance x line length; mutual elements and shunts omitted.\n');
fprintf(fid,'Regulator intermediate buses contracted; tap and phase shifts ignored; low-voltage 610 omitted.\n');
fprintf(fid,'Normally open switch lines omitted. Branch scalar reactance at harmonic h is scaled by h in the unchanged original form_zbus_harmonic.\n');
fclose(fid);
fprintf('[IEEE123] Prepared feeder-derived scalar equivalent: %d buses, %d branches.\n',N,size(line_data,1));
end

function codes=pub_parse_linecodes(path)
raw=splitlines(string(fileread(path)));
codes=containers.Map('KeyType','char','ValueType','any');
id='';nph=1;R=[];X=[];
for k=1:numel(raw)
    s=strtrim(regexprep(char(raw(k)),'!.*$',''));
    if isempty(s),continue;end
    tok=regexpi(s,'^new\s+linecode\.([^\s]+)','tokens','once');
    if ~isempty(tok)
        if ~isempty(id) && ~isempty(R) && ~isempty(X)
            codes(id)=[pub_matrix_diag(R,nph),pub_matrix_diag(X,nph)];
        end
        id=lower(tok{1});R=[];X=[];nph=1;
    end
    ph=regexpi(s,'nphases\s*=\s*(\d+)','tokens','once');
    if ~isempty(ph),nph=str2double(ph{1});end
    tr=regexpi(s,'\brmatrix\s*=\s*[\[\(]([^\]\)]+)[\]\)]','tokens','once');
    if ~isempty(tr),R=pub_all_numbers(tr{1});end
    tx=regexpi(s,'\bxmatrix\s*=\s*[\[\(]([^\]\)]+)[\]\)]','tokens','once');
    if ~isempty(tx),X=pub_all_numbers(tx{1});end
end
if ~isempty(id) && ~isempty(R) && ~isempty(X)
    codes(id)=[pub_matrix_diag(R,nph),pub_matrix_diag(X,nph)];
end
assert(codes.Count>=10,'Incomplete LineCode parse (%d).',codes.Count);
end
function v=pub_all_numbers(s)
words=regexp(s,'[-+]?(?:\d*\.\d+|\d+\.?\d*)(?:[eE][-+]?\d+)?','match');
v=str2double(words);
end
function d=pub_matrix_diag(v,n)
if numel(v)>=n*(n+1)/2
    inds=(1:n).*((1:n)+1)/2;
    d=mean(v(inds));
else
    d=mean(v);
end
end
function [edges,nodes]=pub_parse_master(path,codes)
raw=splitlines(string(fileread(path)));
edges=strings(0,4);nodes=strings(0,1);
for k=1:numel(raw)
    s=strtrim(regexprep(char(raw(k)),'!.*$',''));
    if isempty(s)||isempty(regexpi(s,'^new\s+line\.')),continue;end
    a=pub_val(s,'bus1');b=pub_val(s,'bus2');
    if isempty(a)||isempty(b),error('Line without bus endpoint at original line %d: %s',k,s);end
    a=pub_canon_bus(a);b=pub_canon_bus(b);
    if contains(upper(a),'OPEN')||contains(upper(b),'OPEN'),continue;end
    code=pub_val(s,'linecode');lengthStr=pub_val(s,'length');
    if isempty(lengthStr),len=1;else,len=str2double(lengthStr);end
    assert(isfinite(len)&&len>0,'Bad line length at line %d',k);
    if ~isempty(code)
        key=lower(code);
        assert(isKey(codes,key),'LineCode %s not found for source line %d',key,k);
        zx=codes(key)*len;
    else
        r=pub_val(s,'r1');x=pub_val(s,'x1');
        if isempty(r)||isempty(x),error('Non-LineCode branch missing r1/x1: %s',s);end
        zx=[str2double(r) str2double(x)]*len;
    end
    if zx(1)<=0 || any(~isfinite(zx)),error('Bad impedance for line at %d',k);end
    edges(end+1,:)=[a b string(sprintf('%.15g',zx(1))) string(sprintf('%.15g',zx(2)))]; %#ok<AGROW>
    nodes(end+1:end+2,1)=[a;b]; %#ok<AGROW>
end
end
function value=pub_val(s,key)
t=regexpi(s,['(?<![\w])' key '\s*=\s*([^\s]+)'],'tokens','once');
if isempty(t),value='';else,value=t{1};end
end
function b=pub_canon_bus(name)
t=regexp(name,'^[^\.]+','match','once');
b=string(t);
% A contracted ideal tap regulator alias; not a generic removal of suffix.
if any(strcmpi(b,{'150r','9r','25r','160r'}))
    b=extractBefore(b,strlength(b));
end
end
