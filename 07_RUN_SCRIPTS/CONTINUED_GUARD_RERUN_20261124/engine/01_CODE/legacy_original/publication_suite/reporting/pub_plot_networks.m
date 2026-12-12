function pub_plot_networks()
% Original feeder branches + official 123 feeder-derived equivalent.
root=fileparts(fileparts(mfilename('fullpath')));
out=fullfile(root,'publication_results','10_networks');
if ~exist(out,'dir'),mkdir(out);end
for net={'IEEE33','IEEE69','IEEE123'}
 n=net{1};
 if strcmp(n,'IEEE123')
  meta=pub_ieee123_meta();L=meta.lineData;
  [cfg,~]=pub_ieee123_preset(55);
 else
  [L,~]=get_network_data(n);[cfg,~]=default_config(n);
  if strcmp(n,'IEEE69'),cfg.meas_nodes=get_measurement_set(35,n);end
 end
 N=cfg.node_num;
 [X,Y]=pub_radial_layout(L,N);
 f=figure('Visible','off','Color','white','Position',[100 100 1390 620]);
 ax=axes(f);hold(ax,'on');set(ax,'FontName','Times New Roman','FontSize',10,'Box','off');axis(ax,'off');
 for k=1:size(L,1)
     plot(ax,X(L(k,1:2)),Y(L(k,1:2)),'-','Color',[0.53 0.58 0.63],'LineWidth',0.92);
 end
 scatter(ax,X,Y,19,[0.96 0.96 0.96],'filled','MarkerEdgeColor',[0.35 0.38 0.40],'LineWidth',0.6);
 meas=setdiff(cfg.meas_nodes,cfg.source_nodes);
 scatter(ax,X(meas),Y(meas),31,'s','MarkerFaceColor',[0.08 0.40 0.76], ...
     'MarkerEdgeColor',[0.08 0.40 0.76]);
 src=cfg.source_nodes;
 scatter(ax,X(src),Y(src),95,'p','MarkerFaceColor',[0.82 0.20 0.18], ...
     'MarkerEdgeColor',[0.65 0.10 0.10]);
 both=intersect(src,cfg.meas_nodes);
 if ~isempty(both)
 scatter(ax,X(both),Y(both),105,'p','MarkerFaceColor',[0.82 0.20 0.18], ...
      'MarkerEdgeColor',[0.06 0.33 0.67],'LineWidth',1.4);
 end
 scatter(ax,X(1),Y(1),100,'h','MarkerFaceColor',[0.12 0.12 0.12],'MarkerEdgeColor','k');
 for j=unique([1,2,src(:)'])
     text(ax,X(j)+0.18,Y(j)+0.12,sprintf('%d',j),'FontName','Times New Roman','FontSize',9);
 end
 title(ax,sprintf('%s feeder%s — %d equivalent buses, %d meters, %d sources', ...
     n,pub_network_suffix(n),N,numel(cfg.meas_nodes),numel(src)),'FontWeight','normal');
 hMeter=scatter(ax,nan,nan,35,'s','MarkerFaceColor',[0.08 0.40 0.76],'MarkerEdgeColor','none');
 hSource=scatter(ax,nan,nan,90,'p','MarkerFaceColor',[0.82 0.20 0.18],'MarkerEdgeColor','none');
 hSlack=scatter(ax,nan,nan,80,'h','MarkerFaceColor',[0.12 0.12 0.12],'MarkerEdgeColor','none');
 legend(ax,[hMeter,hSource,hSlack],{'Measurement','Harmonic source','Substation'}, ...
     'Location','southoutside','Orientation','horizontal','Box','off');
 axis(ax,'tight');
 pub_export_figure(f,out,sprintf('Fig_Network_Topology_%s',n));
end
end
function s=pub_network_suffix(net)
if strcmp(net,'IEEE123'),s='-derived scalar equivalent';else,s='';end
end
function [X,Y]=pub_radial_layout(L,N)
% Deterministic DFS layout for radial networks: no artificial topology.
adj=cell(N,1);
for k=1:size(L,1)
 a=L(k,1);b=L(k,2);
 adj{a}=[adj{a},b];adj{b}=[adj{b},a];
end
for k=1:N,adj{k}=sort(adj{k});end
X=zeros(1,N);Y=zeros(1,N);visited=false(1,N);leaves=0;
visit(1,0,0);
if ~all(visited),error('Cannot draw disconnected feeder');end
Y=Y-max(Y)/2;
    function pos=visit(node,parent,depth)
       visited(node)=true;X(node)=depth;
       children=setdiff(adj{node},parent,'stable');
       yy=[];
       for q=children
          if ~visited(q),yy(end+1)=visit(q,node,depth+1);end %#ok<AGROW>
       end
       if isempty(yy),leaves=leaves+1;pos=leaves;
       else,pos=mean(yy);end
       Y(node)=pos;
    end
end
