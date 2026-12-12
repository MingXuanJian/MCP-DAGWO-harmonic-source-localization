function root=startup_publication()
% Add legacy algorithm and NEW additive publication-suite folders.
root=fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));
fprintf('MCP-DAGWO original algorithms + publication suite: %s\n',root);
end
