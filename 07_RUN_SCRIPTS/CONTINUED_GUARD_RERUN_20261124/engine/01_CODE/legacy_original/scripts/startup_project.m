function startup_project()
% Add all project folders to MATLAB path.
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
    addpath(genpath(projectRoot));
    fprintf('MCP-DAGWO project loaded: %s\n', projectRoot);
end
