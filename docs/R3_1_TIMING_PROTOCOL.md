# R3.1补正说明：统一计时边界与运行时间导出

## 1. 算法版本保持

正式方法仍为冻结的 V5-S1 + 原版S2 + V7-S3。R3.1只调整计时口径与结果字段，不修改主算法机制，也不修改R3满秩增量OMP选列规则。NN-SP继续作为显式备用接口，默认不启用。

## 2. 统一计时定义

所有独立算法采用同一端到端边界：

\[
T_{\mathrm{runtime}}=
T_{\mathrm{preprocess}}+
T_{\mathrm{solver}}+
T_{\mathrm{postprocess}}.
\]

指标计算单独记录为 `EvaluationSeconds`，不计入 `RuntimeSeconds`。所有时间均为MATLAB墙钟时间（秒）。

- `SharedInputPreparationSeconds`：构造网络、谐波量测、噪声和共享归一化模型的时间。该时间对同一试验的所有方法相同，单独报告，不重复计入任何方法的 `RuntimeSeconds`。
- `PreprocessSeconds`：算法专属的参数准备、初始化和必要的算法内部预处理。
- `SolverSeconds`：数值求解器运行时间；随机算法累加该方法所有启动的求解时间。
- `PostprocessSeconds`：支持集提取、幅值重估及方法规定的最终修正。
- `EvaluationSeconds`：Precision、MSE、RelRes等评价指标的计算时间，独立报告。
- `RuntimeSeconds`：前三项之和，是论文中用于比较算法计算时间的主口径。
- `SearchSeconds`：随机搜索类方法的求解时间，作为 `SolverSeconds` 的辅助拆分字段。
- `RefinementSeconds`：MCP-DAGWO最终一次S3修正耗时，已包含在完整方法的 `PostprocessSeconds` 和 `RuntimeSeconds` 中，不得再次相加。
- `NumStarts`：实际独立搜索启动数。

## 3. 各方法计时范围

### LS、Ridge、OMP、FISTA-LASSO、Elastic-Net

`SolverSeconds`覆盖各自的数值求解过程；`PostprocessSeconds`覆盖统一的Top-K支持提取和原有非负幅值重估；`EvaluationSeconds`单独计算。

OMP内部的列归一化与满秩增量选列属于OMP求解器本身，计入 `SolverSeconds`。

### PSO-MCP、GWO-MCP及消融群体算法

`SolverSeconds`为所有独立启动时间之和，包含随机种子设置、群体搜索及最优启动选择过程；`PostprocessSeconds`为获胜解的Top-K提取、幅值重估。正式实验的30次启动全部计入。

### MCP-DAGWO-raw与MCP-DAGWO

共享量测模型在 `fx_network_case` 中构造一次，所有方法共用；MCP-DAGWO不再重复构造该模型。其算法专属初始化（选项配置和warm-start向量）计入 `PreprocessSeconds`。

- `MCP-DAGWO-raw`：预处理 + 30次S1/S2搜索 + 初始支持提取与固定支持幅值重估。
- `MCP-DAGWO`：在raw范围上增加一次S3修正。
- 两者的评价时间分别记录，不计入算法运行时间。

因此，完整方法的运行时间包含S3，不会只报告搜索时间或最快启动时间。

### LSR候选策略

LSR三种策略共享同一个上游S1/S2搜索结果，因此只记录候选构造和固定支持拟合的 `PolicyIncrementalSeconds`，并将 `TimingScope` 标记为 `incremental_policy_only`。其 `RuntimeSeconds` 留空，不与独立定位算法作端到端耗时排名。

## 4. 输出文件

每个阶段/网络目录生成：

- `raw.csv`：逐次实验的定位指标与完整计时分解。
- `summary.csv`：定位指标和时间统计。
- `runtime_raw.csv`：逐次实验计时数据。
- `runtime_summary.csv`：平均、中位数、标准差和IQR。
- `runtime_comparison.csv`：供绘图与方法比较直接调用的汇总表。
- `summary_publication.csv`：论文展示用定位指标表。

`RuntimeObservations`记录有效端到端时间观测数。LSR策略没有独立端到端时间，其时间保存在 `PolicyIncrementalSeconds` 中。

## 5. 公平性与解释边界

所有独立方法使用相同的共享输入和归一化模型，且在同一MATLAB进程与同一硬件环境中测量。共享输入构造时间单独报告；算法专属求解和后处理纳入各自运行时间。确定性方法不人为重复启动；随机算法按正式协议完成全部启动。

运行时间具有硬件、MATLAB版本、并行设置和系统负载依赖性。正式比较应在同一设备、同一MATLAB版本、相近后台负载下完成30次量测重复。QUICK每条件仅1次重复，只用于验证流程，不用于速度优势或统计显著性主张。

## 6. 本机运行顺序

本次测试目录：`D:\MCP测试\MCP_DAGWO_Final_Research_Project`

R3.1协议标识已更新。此前R3 QUICK结果必须归档后再运行，不能与R3.1结果拼接。

```matlab
root = 'D:\MCP测试\MCP_DAGWO_Final_Research_Project';
oldDir = fullfile(root,'04_RESULTS','QUICK');
backupDir = fullfile(root,'04_RESULTS','QUICK_R3_FULLRANK_ARCHIVE');
if isfolder(oldDir)
    if isfolder(backupDir)
        error('归档目录已存在，请先检查。');
    end
    movefile(oldDir,backupDir);
end

cd(fullfile(root,'07_RUN_SCRIPTS'));
clear functions; rehash;
startup_final_project;
run_final_project('check');
run_final_project('smoke','ALL','quick');
fx_progress('quick');
```

R3.1源码尚未由用户本机MATLAB执行。只有上述check与smoke完成且所有阶段有效后，才进入正式实验。
