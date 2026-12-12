function opt=mcp_v7_settings(opt,cfg)
%MCP_V7_SETTINGS V5 frozen algorithm, only skip unnecessary bounded support fits.
% No network-name, test-label, optimizer-result, or scene-specific switching.
% S1=V5 fixed residual-guided DAGWO; S2=original MCP shrinkage and elites.
% S3=V5 SimpleGuard with conservative least-squares lower-bound screening.
opt=mcp_v5_settings(opt,cfg);
if ~isfield(opt,'v7EnableScreen'),opt.v7EnableScreen=true;end
if ~isfield(opt,'v7MinRcond'),opt.v7MinRcond=1e-10;end
if ~isfield(opt,'v7SlackRelative'),opt.v7SlackRelative=1e-8;end
if ~isfield(opt,'v7SlackAbsolute'),opt.v7SlackAbsolute=1e-12;end
assert(isscalar(opt.v7EnableScreen) && (opt.v7EnableScreen==0 || opt.v7EnableScreen==1));
assert(opt.v7MinRcond>0 && opt.v7MinRcond<1);
assert(opt.v7SlackRelative>=0 && opt.v7SlackAbsolute>=0);
end
