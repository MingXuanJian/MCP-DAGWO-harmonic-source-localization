function projectRoot = startup_final()
%STARTUP_FINAL Add the finalized MCP-DAGWO MATLAB source to the path.
% Run once from anywhere: startup_final() if this matlab/ folder is on path.
    projectRoot = fileparts(mfilename('fullpath'));
    addpath(genpath(projectRoot));
end
