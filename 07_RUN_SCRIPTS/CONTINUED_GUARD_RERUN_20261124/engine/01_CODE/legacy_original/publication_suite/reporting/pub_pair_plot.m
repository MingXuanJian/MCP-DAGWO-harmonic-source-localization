function pub_pair_plot(T,stage,net,outDir)
% Same-experiment precision/MSE panels exported together, complete legends.
[C,lineStyles,marks,labels]=pub_plot_style();
if strcmp(stage,'main')
    keys={"IEEE33|20","IEEE33|14","IEEE69|35","IEEE123|55"};
    xt={'33: M=20','33: M=14','69: M=35','123: M=55'};
    xs=1:numel(keys); xstr='Main benchmark configurations';
elseif strcmp(stage,'measurement')
    xs=unique(T.M)';xt=arrayfun(@num2str,xs,'UniformOutput',false);xstr='Number of measuring buses';
else
    xs=unique(T.SNR_dB)';xt=arrayfun(@num2str,xs,'UniformOutput',false);xstr='SNR (dB)';
end
f=figure('Visible','off','Color','white','Position',[100 100 1350 625]);
tlo=tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
axs=[nexttile(tlo,1),nexttile(tlo,2)];
h=gobjects(1,numel(labels));
for k=1:2
 ax=axs(k);hold(ax,'on');grid(ax,'on');set(ax,'FontName','Times New Roman','FontSize',11,...
    'LineWidth',0.8,'TickDir','out','GridAlpha',0.13,'Box','off');
 for j=1:numel(labels)
   Y=nan(size(xs));
   for ix=1:numel(xs)
      if strcmp(stage,'main')
         parts=split(keys{ix},'|');
         hit=string(T.Network)==parts(1)&T.M==str2double(parts(2))&string(T.Method)==string(labels{j});
      else
         if strcmp(stage,'measurement'),hit=string(T.Network)==string(net)&T.M==xs(ix)&string(T.Method)==string(labels{j});
         else,hit=string(T.Network)==string(net)&T.SNR_dB==xs(ix)&string(T.Method)==string(labels{j});end
      end
      if any(hit)
         if k==1,Y(ix)=mean(T.Precision(hit));else,Y(ix)=mean(T.MSE(hit));end
      end
   end
   if k==2,Y(Y<=0)=nan;end
   width=1.35;if strcmp(labels{j},'MCP-DAGWO'),width=2.6;end
   hNow=plot(ax,xs,Y,'Color',C(j,:),'LineStyle',lineStyles{j},'Marker',marks{j}, ...
      'MarkerSize',6,'LineWidth',width,'DisplayName',labels{j});
   if k==1,h(j)=hNow;end
 end
 ax.XLim=[min(xs)-0.3 max(xs)+0.3];
 set(ax,'XTick',xs,'XTickLabel',xt);
 xlabel(ax,xstr,'FontName','Times New Roman');
 if k==1
    ylabel(ax,'Mean precision','FontName','Times New Roman');ylim(ax,[0,1.03]);
    title(ax,'(a) Source-location precision','FontWeight','normal');
 else
    set(ax,'YScale','log');ylabel(ax,'Mean current MSE (A^2)','FontName','Times New Roman');
    title(ax,'(b) Harmonic-current estimation error','FontWeight','normal');
 end
end
lgd=legend(axs(1),h,labels,'FontName','Times New Roman','FontSize',9,...
   'NumColumns',3,'Box','off');
lgd.Layout.Tile='south';
if strcmp(stage,'main'),stem='Fig_Main_ThreeFeeder_Precision_MSE';
else,stem=sprintf('Fig_%s_%s_Precision_MSE',stage,net);end
pub_export_figure(f,outDir,stem);
end
