function [C,style,markers,labels]=pub_plot_style()
% Fixed per-method publication palette. Complete MCP-DAGWO is pure black.
labels={'LS','Ridge','OMP','FISTA-LASSO','Elastic-Net', ...
        'PSO-MCP','GWO-MCP','MCP-DAGWO-raw','MCP-DAGWO'};
C=[0.08 0.65 0.76; 0.57 0.40 0.14; 0.00 0.48 0.36; ...
   0.08 0.38 0.78; 0.53 0.26 0.68; 0.84 0.21 0.40; ...
   0.91 0.52 0.13; 0.50 0.50 0.50; 0.00 0.00 0.00];
style={'-','--','-.','-','--','-.','-','--','-'};
markers={'o','s','d','^','v','>','<','x','p'};
end
