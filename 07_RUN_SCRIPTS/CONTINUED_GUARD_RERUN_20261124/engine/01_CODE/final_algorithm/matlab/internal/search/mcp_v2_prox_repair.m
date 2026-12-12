function qOut = mcp_v2_prox_repair(q,model,opt,tau)
% One smooth-gradient + MCP proximal step in the PHYSICAL CURRENT domain.
% Target: wR*||A_raw*I-y||^2/yEnergy + wL2*||I||^2/n
%         + (wMCP/n)*sum(MCP_lambda,gamma(I)), I>=0.
% If maxSupport>0, the ORIGINAL cardinality cap is subsequently imposed;
% that projection is NOT the proximal map of the unconstrained MCP target.
    q = q(:);
    scale = model.scaleVec(:);
    I = max(0,q./scale);
    Araw = model.A_raw;
    n = model.dim;
    yE = model.yEnergy + eps;
    gradient = 2*opt.wResidual/yE * (Araw'*(Araw*I-model.y)) ...
             + 2*opt.wL2/n * I;
    v = max(0,I-tau*gradient);
    c = tau*opt.wMCP/n;
    g = opt.gammaMCP;
    lambda = opt.lambdaMCP;
    if ~(c>0 && c<g)
        error('MCP prox requires 0 < tau*wMCP/dim < gamma.');
    end
    Inew = v;
    idx0 = v <= c*lambda;
    idxM = v > c*lambda & v <= g*lambda;
    Inew(idx0) = 0;
    Inew(idxM) = (v(idxM)-c*lambda)/(1-c/g);
    Inew = min(max(Inew,0),opt.Imax);
    if isfield(opt,'v2KeepOriginalSupportCap') && opt.v2KeepOriginalSupportCap && opt.maxSupport>0
        keepN = min(numel(Inew),opt.maxSupport);
        [~,ord] = sort(Inew,'descend');
        keep = false(numel(Inew),1);
        keep(ord(1:keepN)) = true;
        Inew(~keep) = 0;
    end
    qOut = (Inew.*scale)';
end
