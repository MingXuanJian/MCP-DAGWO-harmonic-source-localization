function pub_three_line_table(T,path,caption,label)
% Booktabs LaTeX three-line table, physical evaluation metrics only.
% Display format: exponential notation with 3 decimal places.
if isempty(T),return;end
[folder,~,~]=fileparts(path);if ~exist(folder,'dir'),mkdir(folder);end
T=sortrows(T,{'Network','Condition','Method'});
fid=fopen(path,'w','n','UTF-8');assert(fid>=0,'Cannot open table output');
cleanup=onCleanup(@()fclose(fid));
fprintf(fid,'%% Auto-generated from formal summary.csv (not smoke or legacy output).\n');
fprintf(fid,'\\begin{table}[htbp]\n\\centering\n\\caption{%s}\n\\label{%s}\n',caption,label);
fprintf(fid,'\\small\n\\begin{tabular}{lllrrr}\n\\toprule\n');
fprintf(fid,'Network & Condition & Method & Precision & MSE ($\\mathrm{A}^2$) & RelRes \\\\\n\\midrule\n');
for i=1:height(T)
 name=pub_tex_escape(char(T.Method(i)));
 net=pub_tex_escape(char(T.Network(i)));
 condition=pub_tex_escape(pub_condition_label(T(i,:)));
 fprintf(fid,'%s & %s & %s & %.3e & %.3e & %.3e \\\\\n',net,condition,name,T.Precision(i),T.MSE(i),T.RelRes(i));
end
fprintf(fid,'\\bottomrule\n\\end{tabular}\n\\end{table}\n');
end
function s=pub_condition_label(T)
s=sprintf('M%d / SNR%d / K%d',T.M(1),T.SNR_dB(1),T.K(1));
if T.Lambda(1)~=0.015||T.Gamma(1)~=4
 s=[s sprintf(' / L%.3g G%.2g',T.Lambda(1),T.Gamma(1))];end
if T.Policy(1)~="none",s=[s ' / ' char(T.Policy(1))];end
end
function s=pub_tex_escape(s)
s=strrep(s,'_','\_');s=strrep(s,'%','\%');s=strrep(s,'&','\&');
end
