function pub_export_figure(fig,outDir,fileStem)
if ~exist(outDir,'dir'),mkdir(outDir);end
set(fig,'Color','white','PaperPositionMode','auto','InvertHardcopy','off');
try
 exportgraphics(fig,fullfile(outDir,[fileStem '.pdf']),'ContentType','vector','BackgroundColor','white');
catch err
 warning('PDF vector export failed (%s). Falling back to print -dpdf.',err.message);
 print(fig,fullfile(outDir,[fileStem '.pdf']),'-dpdf','-painters');
end
exportgraphics(fig,fullfile(outDir,[fileStem '.png']),'Resolution',300,'BackgroundColor','white');
close(fig);
end
