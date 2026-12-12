function ctx=mcp_v7_residual_lb_setup(Z,U,nodes)
%MCP_V7_RESIDUAL_LB_SETUP Precompute Gram data for relaxed REAL-current LS.
% Target method fits nonnegative, upper-bounded, ridge-regularized real currents.
% Dropping those constraints and ridge yields a LOWER bound on the squared
% measured-voltage residual for ANY subsequent bounded ridge fit.
% This screening never reads true source locations or injected currents.
nodes=double(nodes(:)');
A=[real(Z(:,nodes));imag(Z(:,nodes))];
y=[real(U(:));imag(U(:))];
scale=max(sqrt(sum(A.^2,1)),1e-14);
An=bsxfun(@rdivide,A,scale);
ctx.nodes=nodes;
ctx.G=An'*An;
ctx.h=An'*y;
ctx.yy=real(y'*y);
ctx.denom=real(U(:)'*U(:))+eps;
assert(all(isfinite(ctx.G(:))) && all(isfinite(ctx.h(:))));
end
