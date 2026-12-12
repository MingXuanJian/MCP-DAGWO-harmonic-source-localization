function pub_plot_parameter(T,net,outDir)
T=T(string(T.Method)=="MCP-DAGWO",:);
L=sort(unique(T.Lambda));G=sort(unique(T.Gamma));
assert(~isempty(L)&&~isempty(G));
P=nan(numel(G),numel(L));E=P;
for i=1:numel(G)
 for j=1:numel(L)
  hit=T.Lambda==L(j)&T.Gamma==G(i);
  P(i,j)=mean(T.Precision(hit));E(i,j)=mean(T.MSE(hit));
 end
end
f=figure('Visible','off','Color','white','Position',[100 100 1200 505]);
t=tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
for k=1:2
 ax=nexttile(t,k);
 if k==1,data=P;heading='(a) Mean precision';else,data=E;heading='(b) Mean current MSE';end
 imagesc(ax,data);colormap(ax,parula(256));colorbar(ax);
 set(ax,'YDir','normal','FontName','Times New Roman','FontSize',11,...
    'XTick',1:numel(L),'XTickLabel',compose('%.3f',L), ...
    'YTick',1:numel(G),'YTickLabel',compose('%g',G),'TickDir','out');
 xlabel(ax,'MCP \lambda');ylabel(ax,'MCP \gamma');title(ax,heading,'FontWeight','normal');
 for i=1:numel(G)
  for j=1:numel(L)
   text(ax,j,i,sprintf('%.2g',data(i,j)),'HorizontalAlignment','center','FontSize',8,'Color',[0 0 0]);
  end
 end
end
pub_export_figure(f,outDir,sprintf('Fig_MCP_Parameter_%s_Precision_MSE',net));
end
