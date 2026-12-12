function R=sa_predictive_guard(Z,U,Sraw,Sfull,candidateSupports,opt,SNR)
% Fixed measurement-only exploratory selector. Original Raw and Full are
% explicit candidates. Small apparent residual gains require paired
% leave-one-sensor-out prediction improvement; no truth is accepted.
    U=U(:);M=size(Z,1);N=size(Z,2);K=numel(Sraw);
    supports=unique([sort(Sraw);sort(Sfull);sort(candidateSupports,2)],'rows','stable');
    C=size(supports,1);currents=zeros(N,C);scores=zeros(C,1);loss=zeros(M,C);
    for c=1:C
        currents(:,c)=mcp_v2_nnls_ridge(Z,U,supports(c,:),N,opt);
        scores(c)=norm(U-Z*currents(:,c))^2/(norm(U)^2+eps);
        for m=1:M
            train=true(M,1);train(m)=false;
            I=mcp_v2_nnls_ridge(Z(train,:),U(train),supports(c,:),N,opt);
            loss(m,c)=abs(U(m)-Z(m,:)*I)^2/(norm(U)^2+eps);
        end
    end
    originalFull=find(ismember(supports,sort(Sfull),'rows'),1);
    margin=scores(1)-scores(originalFull);
    gate=max([opt.v5GuardAbsolute,opt.v5GuardRelative*scores(1),opt.v5NoiseFraction*10^(-SNR/10)]);
    cv=sum(loss,1)';[~,bestCV]=min(cv);
    delta=loss(:,1)-loss(:,bestCV);cvGain=sum(delta);se=sqrt(M)*std(delta);
    % One standard-error rule favors unchanged Raw when predictive evidence
    % is weak. This is a selection heuristic, not a significance guarantee.
    if margin>gate
        idx=originalFull;reason='substantial residual improvement from original Full';
    elseif cvGain>se+1e-12
        idx=bestCV;reason='small residual regime: paired predictive gain exceeds one SE';
    else
        idx=1;reason='retain Raw: insufficient measured improvement';
    end
    % Alternative endpoint-only gate isolates the benefit of the beam pool.
    endp=unique([1;originalFull]);[~,j]=min(cv(endp));j=endp(j);
    ed=loss(:,1)-loss(:,j);
    if margin>gate,ei=originalFull;
    elseif sum(ed)>sqrt(M)*std(ed)+1e-12,ei=j;else,ei=1;end
    R=struct('support',supports(idx,:),'current',currents(:,idx), ...
        'endpointSupport',supports(ei,:),'endpointCurrent',currents(:,ei), ...
        'supports',supports,'currents',currents,'scores',scores,'cvScores',cv, ...
        'foldLoss',loss,'selectedIndex',idx,'originalFullIndex',originalFull, ...
        'bestCVIndex',bestCV,'rawFullMargin',margin,'inheritedGuard',gate, ...
        'predictiveGain',cvGain,'pairedSE',se,'reason',reason,'fitCount',C*(M+1), ...
        'truthUsed',false,'statisticalGuarantee',false);
end
