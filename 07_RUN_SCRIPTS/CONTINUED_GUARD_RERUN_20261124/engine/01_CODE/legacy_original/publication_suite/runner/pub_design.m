function jobs=pub_design(stage,net,quick)
% Frozen experimental matrix. nRep=30 in all formal conditions.
if nargin<3,quick=false;end
stage=lower(stage);net=upper(net);
if strcmp(net,'IEEE33'),M0=20; else,if strcmp(net,'IEEE69'),M0=35;else,M0=55;end,end
rows={};
switch stage
    case 'main'
        Mlist=M0;
        if strcmp(net,'IEEE33'),Mlist=[20 14];end
        for M=Mlist,rows(end+1,:)={M,40,5,0.015,4,'none'};end %#ok<AGROW>
    case 'measurement'
        switch net
            case 'IEEE33',list=[12 14 16 18 20];
            case 'IEEE69',list=[16 20 25 30 35];
            otherwise,list=[35 45 55 65];
        end
        for M=list,rows(end+1,:)={M,40,5,0.015,4,'none'};end %#ok<AGROW>
    case 'snr'
        for snr=[10 20 30 40 50 60],rows(end+1,:)={M0,snr,5,0.015,4,'none'};end %#ok<AGROW>
    case 'ablation'
        if strcmp(net,'IEEE33'),M0=14;end
        rows={M0,40,5,0.015,4,'none'};
    case 'parameter'
        if strcmp(net,'IEEE33'),M0=14;end
        for lam=[0.015 0.030 0.045 0.055 0.070 0.090]
            for gamma=[2 3 4]
                rows(end+1,:)={M0,40,5,lam,gamma,'none'}; %#ok<AGROW>
            end
        end
    case 'lsr'
        if strcmp(net,'IEEE33'),M0=14;end
        rows={M0,40,5,0.015,4,'candidate_compare'};
    case 'sourcecount'
        assert(strcmp(net,'IEEE33'));
        for K=1:10,rows(end+1,:)={20,40,K,0.015,4,'none'};end %#ok<AGROW>
    otherwise,error('Unknown stage: %s',stage);
end
if quick,rows=rows(1,:);end
n=size(rows,1);jobs=struct('M',{},'SNR',{},'K',{},'Lambda',{},'Gamma',{},'Policy',{},'Key',{});
for i=1:n
    C=rows(i,:);
    jobs(i).M=C{1};jobs(i).SNR=C{2};jobs(i).K=C{3};jobs(i).Lambda=C{4};jobs(i).Gamma=C{5};jobs(i).Policy=char(C{6});
    jobs(i).Key=sprintf('M%03d_SNR%03d_K%02d_L%05d_G%02d',C{1},C{2},C{3},round(1e5*C{4}),C{5});
end
end
