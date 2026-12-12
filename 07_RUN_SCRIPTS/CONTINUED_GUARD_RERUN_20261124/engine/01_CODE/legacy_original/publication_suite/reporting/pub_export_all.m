function pub_export_all()
% Generate only from FULLY completed 30-repetition formal summaries.
root=fileparts(fileparts(mfilename('fullpath')));
outRoot=fullfile(root,'publication_results');
figMain=fullfile(outRoot,'09_figures','main');
figApp=fullfile(outRoot,'09_figures','appendix');
tabMain=fullfile(outRoot,'08_tables','main');
tabApp=fullfile(outRoot,'08_tables','appendix');
stages={'main','measurement','snr','ablation','parameter','lsr','sourcecount'};
dirs={'01_main','02_measurement','03_snr','04_ablation','05_parameter','06_lsr','07_sourcecount'};
allSummary=containers.Map();
for s=1:numel(stages)
 for net={'IEEE33','IEEE69','IEEE123'}
  network=net{1};
  if ismember(stages{s},{'ablation','parameter','lsr'})&&strcmp(network,'IEEE69'),continue;end
  if strcmp(stages{s},'sourcecount')&&~strcmp(network,'IEEE33'),continue;end
  folder=fullfile(outRoot,dirs{s},network);name=[stages{s} '_' network];
  csv=fullfile(folder,'summary.csv');
  if ~isfile(csv),fprintf('[export] skip missing %s\n',name);continue;end
  T=readtable(csv,'TextType','string');
  jobs=pub_design(stages{s},network,false);
  if numel(unique(T.Condition))~=numel(jobs) || any(T.Replicates~=30)
   warning('Skipping INCOMPLETE %s: expected %d conditions x 30 repetitions.',name,numel(jobs));continue;
  end
  % Each method must appear for each condition; method count per condition constant.
  cnt=groupsummary(T,'Condition');
  if numel(unique(cnt.GroupCount))~=1
      warning('Skipping %s: incomplete method coverage.',name);continue;
  end
  allSummary(name)=T;
  pub_three_line_table(T,fullfile(tabApp,['Appendix_' name '.tex']), ...
        sprintf('Complete %s results on %s.',stages{s},network),['tab:app_' name]);
  switch stages{s}
    case {'measurement','snr'}
        pub_pair_plot(T,stages{s},network,figMain);
    case 'ablation'
        pub_plot_ablation(T,network,figMain);
    case 'parameter'
        pub_plot_parameter(T,network,figApp);
    case 'lsr'
        pub_plot_lsr(T,network,figMain);
  end
 end
end
mainKeys={'main_IEEE33','main_IEEE69','main_IEEE123'};
if all(cellfun(@(k)isKey(allSummary,k),mainKeys))
 T=[allSummary('main_IEEE33');allSummary('main_IEEE69');allSummary('main_IEEE123')];
 pub_pair_plot(T,'main','ALL',figMain);
 pub_three_line_table(T,fullfile(tabMain,'Table_Main_Three_Networks.tex'), ...
     'Main comparison on three distribution feeder benchmarks (30 independent trials per setting).','tab:main_three_networks');
 fprintf('[export] Three-network main table and pair figure complete.\n');
else
 warning('Three-network main figure/table postponed until all three formal main groups finish.');
end
try,pub_plot_networks();catch err,warning('Network figure not exported: %s',err.message);end
end
