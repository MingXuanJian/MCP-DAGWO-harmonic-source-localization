function [lower,stable]=mcp_v7_residual_lower_bound(ctx,S,opt)
%MCP_V7_RESIDUAL_LOWER_BOUND Conservative score lower bound for a support.
% lower <= unconstrained LS residual (up to a conservative roundoff margin)
%       <= bounded/nonnegative/ridge-refitted voltage residual.
% If numerically unreliable, return -Inf so the real fit is NOT skipped.
[ok,indices]=ismember(double(S(:)'),ctx.nodes);
stable=false;lower=-inf;
if ~all(ok)||isempty(indices),return;end
G=ctx.G(indices,indices);b=ctx.h(indices);
condition=rcond(G);
if ~isfinite(condition)||condition<opt.v7MinRcond,return;end
sol=G\b;
projection=real(b'*sol);
if ~isfinite(projection),return;end
slack=opt.v7SlackRelative*ctx.yy+opt.v7SlackAbsolute*ctx.denom;
residualLower=max(0,ctx.yy-projection-slack);
lower=residualLower/ctx.denom;
stable=isfinite(lower);
end
