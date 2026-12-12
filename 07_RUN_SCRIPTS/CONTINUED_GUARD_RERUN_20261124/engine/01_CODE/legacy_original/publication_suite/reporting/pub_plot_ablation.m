function pub_plot_ablation(T,net,outDir)
methods={'GWO-RES','GWO-MCP','DA-GWO-MCP','MCP-DAGWO-raw','MCP-DAGWO'};
clr=[0.20 0.52 0.71;0.87 0.46 0.17;0.40 0.57 0.34;0.48 0.48 0.48;0 0 0];
vals=nan(numel(methods),2);
for i=1:numel(methods)
 hit=string(T.Method)==methods{i};
 if any(hit),vals(i,:)=[mean(T.Precision(hit)),mean(T.MSE(hit))];end
end
f=figure('Visible','off','Position',[100 100 1240 575],'Color','white');
t=tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
for panel=1:2
 ax=nexttile(t,panel);
 b=bar(ax,1:numel(methods),vals(:,panel),'FaceColor','flat','EdgeColor','none','BarWidth',0.68);
 b.CData=clr;
 set(ax,'XTick',1:numel(methods),'XTickLabel',methods,'XTickLabelRotation',27, ...
    'FontName','Times New Roman','FontSize',10,'GridAlpha',0.13,'TickDir','out','Box','off');
 grid(ax,'on');
 if panel==1,ylabel(ax,'Mean precision');ylim(ax,[0,1.03]);title(ax,'(a) Precision','FontWeight','normal');
 else,set(ax,'YScale','log');ylabel(ax,'Mean current MSE (A^2)');title(ax,'(b) MSE','FontWeight','normal');end
end
pub_export_figure(f,outDir,sprintf('Fig_Ablation_%s_Precision_MSE',net));
end
