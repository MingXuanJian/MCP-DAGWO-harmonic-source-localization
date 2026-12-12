function [Sbest,Ibest,info,fitLog] = mcp_v5_anchor(base,S0,Z,U,cfg,opt)
%MCP_V5_ANCHOR Identical search order and scoring to mcp_v2_lsr.
% Additionally records EVERY bounded refit for cost and support audit.
% Returns the exact matched-cap, non-oracle V2 LSR reference result.
    Sbest=sort(unique(S0(:)'));
    assert(numel(Sbest)==cfg.K_known,'Unexpected initial support size.');
    base=sort(unique([base(:);Sbest(:)]'));
    fitLog=struct('S',{},'I',{},'score',{});
    [bestScore,Ibest]=scoreOne(Sbest);
    startScore=bestScore;nFit=1;nSwaps=0;
    for pass=1:opt.v2LocalPasses
        Snext=Sbest;Inext=Ibest;scoreNext=bestScore;
        outside=setdiff(base,Sbest);
        halted=false;
        for ii=1:cfg.K_known
            for jj=1:numel(outside)
                if nFit>=opt.v5FitBudget,halted=true;break;end
                test=Sbest;test(ii)=outside(jj);test=sort(unique(test));
                if numel(test)~=cfg.K_known,continue;end
                [val,Ix]=scoreOne(test);nFit=nFit+1;
                if val<scoreNext-1e-14
                    Snext=test;scoreNext=val;Inext=Ix;
                end
            end
            if halted,break;end
        end
        if scoreNext<bestScore-1e-14
            Sbest=Snext;bestScore=scoreNext;Ibest=Inext;nSwaps=nSwaps+1;
        else
            break;
        end
        if halted,break;end
    end
    info=struct('initialScore',startScore,'finalScore',bestScore,...
        'fitCount',nFit,'swapPasses',nSwaps,'globalCertified',false);
    assert(numel(fitLog)==nFit,'Anchor fit log mismatch.');
    function [sc,I]=scoreOne(S)
        I=mcp_v2_nnls_ridge(Z,U,S,cfg.node_num,opt);
        sc=norm(U(:)-Z*I)^2/(norm(U(:))^2+eps);
        if ~isfinite(sc),sc=realmax;end
        fitLog(end+1)=struct('S',S(:)','I',I,'score',sc); %#ok<AGROW>
    end
end
