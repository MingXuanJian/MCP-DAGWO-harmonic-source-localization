function pub_plot_lsr(T,net,outDir)
policies={'amplitude','amp_topology','amp_topology_correlation'};
names={'Amplitude','Amplitude + topology','Amplitude + topology + correlation'};
C=[0.20 0.48 0.76;0.88 0.49 0.12;0 0 0];
Y=nan(3,2);
for i=1:3
 I=string(T.Method)==policies{i};
 if any(I),Y(i,:)=[mean(T.Precision(I)),mean(T.MSE(I))];end
end
f=figure('Visible','off','Color','white','Position',[100 100 1180 530]);
t=tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
for k=1:2
 ax=nexttile(t,k);hold(ax,'on');
 b=bar(ax,1:3,Y(:,k),'FaceColor','flat','EdgeColor','none','BarWidth',0.65);b.CData=C;
 set(ax,'FontName','Times New Roman','FontSize',10,'Box','off','TickDir','out','XTick',1:3, ...
   'XTickLabel',names,'XTickLabelRotation',15,'GridAlpha',0.14);grid(ax,'on');
 if k==1,ylabel(ax,'Mean precision');ylim(ax,[0,1.03]);title(ax,'(a) Support-location precision','FontWeight','normal');
 else,set(ax,'YScale','log');ylabel(ax,'Mean current MSE (A^2)');title(ax,'(b) Current-estimation MSE','FontWeight','normal');end
end
pub_export_figure(f,outDir,sprintf('Fig_LSR_Candidates_%s_Precision_MSE',net));
end
