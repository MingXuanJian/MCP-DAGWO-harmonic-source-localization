function [R,S]=pub_merge_rows(dirName)
fs=dir(fullfile(dirName,'records','*.mat'));
assert(~isempty(fs),'No saved trial records in %s',dirName);
R=table();for j=1:numel(fs)
    Q=load(fullfile(fs(j).folder,fs(j).name),'T');
    R=[R;Q.T]; %#ok<AGROW>
end
R=sortrows(R,{'Condition','Rep','Method'});
writetable(R,fullfile(dirName,'raw.csv'));
% Grouped summary only experiment variables and metrics, no status fields.
[grp,keys]=findgroups(R(:,{'Network','Condition','Method','M','SNR_dB','K','Lambda','Gamma','Policy'}));
assert(all(~isnan(grp)),'Missing experimental grouping key');
meanPr=splitapply(@mean,R.Precision,grp);
meanMSE=splitapply(@mean,R.MSE,grp);
meanRes=splitapply(@mean,R.RelRes,grp);
stdPr=splitapply(@std,R.Precision,grp);
stdMSE=splitapply(@std,R.MSE,grp);
NRep=splitapply(@numel,R.Rep,grp);
S=[keys table(NRep,meanPr,meanMSE,meanRes,stdPr,stdMSE, ...
    'VariableNames',{'Replicates','Precision','MSE','RelRes','PrecisionStd','MSEStd'})];
writetable(S,fullfile(dirName,'summary.csv'));
% Human-facing metric-only CSV: scientific notation, 3 decimals. Full precision
% is preserved in raw.csv/summary.csv and every original trial MAT.
P=S(:,{'Network','Condition','Method','M','SNR_dB','K','Precision','MSE','RelRes'});
P.Precision=compose('%.3e',P.Precision);
P.MSE=compose('%.3e',P.MSE);
P.RelRes=compose('%.3e',P.RelRes);
writetable(P,fullfile(dirName,'summary_publication.csv'));
end
