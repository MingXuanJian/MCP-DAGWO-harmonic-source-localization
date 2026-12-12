function [S,I,info]=fx_policy_refine(candidate,S0,Z,U,N,opt)
%FX_POLICY_REFINE Controlled SAME budget+BVLS scoring for all policy pools.
% Mechanism experiment ONLY: this is not the frozen complete V7 S3.
candidate=sort(unique(candidate(:)'));S=sort(unique(S0(:)'));
assert(all(ismember(S,candidate)),'Candidate construction removed initial support.');
K=numel(S);maxFit=min(260,opt.v5FitBudget);
I=mcp_v2_nnls_ridge(Z,U,S,N,opt);
score=norm(U(:)-Z*I)^2/(norm(U(:))^2+eps);
fits=1;cache=containers.Map('KeyType','char','ValueType','any');
cache(sprintf('%d_',S))=struct('S',S,'I',I,'score',score);
for pass=1:2
    before=score;bestS=S;bestI=I;bestScore=score;
    outside=setdiff(candidate,S);
    for j=1:K
        for v=outside(:)'
            if fits>=maxFit,break;end
            trial=S;trial(j)=v;trial=sort(unique(trial));
            if numel(trial)~=K,continue;end
            key=sprintf('%d_',trial);
            if isKey(cache,key)
                z=cache(key);
            else
                fitI=mcp_v2_nnls_ridge(Z,U,trial,N,opt);
                trialScore=norm(U(:)-Z*fitI)^2/(norm(U(:))^2+eps);
                z=struct('S',trial,'I',fitI,'score',trialScore);
                cache(key)=z;fits=fits+1;
            end
            if z.score<bestScore-1e-11
                bestS=z.S;bestI=z.I;bestScore=z.score;
            end
        end
        if fits>=maxFit,break;end
    end
    if bestScore<before-1e-11
        S=bestS;I=bestI;score=bestScore;
    else
        break;
    end
end
info=struct('method','controlled single-node exchange', ...
    'fitCount',fits,'fitBudget',maxFit,'finalScore',score, ...
    'globalCertified',false,'candidateCount',numel(candidate));
end
