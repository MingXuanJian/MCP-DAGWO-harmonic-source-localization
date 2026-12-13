# MCP-DAGWO harmonic-source localization and current reconstruction

This repository contains the current frozen MATLAB implementation, experiment protocol, and complete numerical records for MCP-DAGWO harmonic-source localization and injection-current reconstruction. It replaces the earlier parameter-only snapshot.

The publication version is **V5 S1 + original S2 + ContinuedGuard S3**, release fingerprint `c036317b0d58a86bbd3cda566cb04143e1b8745a03d70719a4d2571a5e8288d3`. Files inside the frozen runner are copied byte for byte from the adopted research project. Public wrappers and verification utilities are outside that package.

## Code and data layout

| Path | Contents |
|---|---|
| `07_RUN_SCRIPTS/CONTINUED_GUARD_RERUN_20261124/` | Frozen solver, baselines, network models, experiment designs, seeds, and runner; `release.json` records source hashes |
| `02_NETWORK_DATA/IEEE123_Derived/` | Archived 125-bus equivalent and measurement configurations, with provenance and internal-index information |
| `04_RESULTS/FORMAL/` | Original full-precision CSV outputs and batch/release metadata |
| GitHub Release `formal-c036317b0d58` | Every original trial MAT, search-archive MAT, CSV, metadata file, and run log |
| `data/` | Per-file SHA-256 manifest and release-asset index |
| `publication_tables/` | Derived publication tables and full statistics, kept separate from the original records |
| `scripts/` | Python download and verification utilities |

## Download the complete original experiment files

The adopted `04_RESULTS/FORMAL` tree contains **5,024 files (5,675,605,625 uncompressed bytes)**: 2,580 trial MAT records, 2,340 search-archive MAT files, CSVs, JSON metadata, the run log, and a data description. The 16 `raw.csv` files contain 15,060 method-result rows across 502 method–condition groups; each group has 30 input repetitions. Every recorded condition, tie, and degradation is included.

Large files are attached to the [formal data release](https://github.com/MingXuanJian/MCP-DAGWO-harmonic-source-localization/releases/tag/formal-c036317b0d58). Separate ZIP archives cover the seven experiment categories, search archive, and metadata. Packaging preserves every original member's bytes; each archive is below GitHub's per-asset limit.

After cloning, run Python 3.11 or later (standard library only):

```bash
python scripts/download_data.py
python scripts/verify_repository.py --require-full-data
```

Allow about 12 GB free space for the 5.68 GB download and extracted files. Alternatively, download every ZIP asset and extract them into the repository root. Existing CSV/JSON files are identical copies of archive members. `data/raw_files_manifest.csv` checks every original file; `data/SHA256SUMS.txt` checks each archive.

`raw.csv` is the original per-method, per-input numeric export. MAT records retain input measurements, reference currents for evaluation, solver outputs, and search information. Aggregated and formatted results are under `publication_tables/`. See [publication layout](docs/publication_layout.md) for the current manuscript numbering and appendix placement; original table filenames retain their stable working numbers. The current [Appendix A/B and complete-results index](publication_tables/manuscript_20261213_appendix_AB/README.md) links the four compact appendix tables to all 19 complete datasets and full-precision trial statistics.

## Reproduce the experiments

Formal runs used MATLAB R2025a, Windows 11, Intel Core i7-13650HX (2.60 GHz), and 16 GB RAM. Bounded least-squares fits use `lsqlin` from Optimization Toolbox, with the frozen implementation's fallback behavior. Verification of archived outputs does not rerun optimizers.

In MATLAB, change to this repository root:

```matlab
RUN_REPRODUCIBILITY('check','quick');   % verify frozen hashes and job design
RUN_REPRODUCIBILITY('smoke','quick');   % tiny interface checks, not paper results
RUN_REPRODUCIBILITY('main','formal');   % full-budget main conditions
```

For a complete independent batch:

```matlab
RUN_REPRODUCIBILITY('all','formal');
RUN_REPRODUCIBILITY('verify','formal');
```

Other stages are `measurement`, `snr`, `ablation`, `parameter`, `sourcecount`, and `lsr`; `progress` reports checkpoint status. New computations go to `04_RESULTS/FORMAL_CANDIDATE/CG_c036317b0d58`, and quick tests to `04_RESULTS/QUICK_CANDIDATE/CG_c036317b0d58`. Adopted `04_RESULTS/FORMAL` data remain unchanged. Repeating the same stage resumes matching checkpoints. The original runner folder and historical “candidate” messages are retained to preserve release hashes; `04_RESULTS/FORMAL/FINAL_RELEASE.json` records final adoption.

## Model and evaluation scope

- Networks: IEEE 33-bus, IEEE 69-bus, and an IEEE 123-derived **125-bus, 124-branch single-phase scalar equivalent**. Equivalent-network bus numbers are internal indices.
- Injections: fifth harmonic, common phase, real nonnegative currents; known source count `K`; upper bound 2.5 A. The reference bus is excluded as an independent injection variable.
- Inputs: 30 repetitions per condition. Stochastic methods use the recorded 30 starts and network-specific population/iteration budgets. Input seeds depend on network, measurement count, SNR, known `K`, and repetition; MCP grid parameters do not change measurement seeds.
- Primary outcomes: localization Precision and full-bus current MSE. Relative residual and exact support recovery are auxiliary outcomes.
- Raw includes the initial fixed-support nonnegative bounded current refit. Full adds LSR on the same upstream candidates. Topology proposes alternatives; measurement-based fitting and internal prediction select supports. Reference labels are used for evaluation, not selection.
- Five strategy groups (`000`, `100`, `010`, `001`, `111`) form a component comparison; they do not estimate a full factorial interaction or establish independent benefit from every mechanism.
- Timing includes method preprocessing, all starts, and postprocessing; shared input preparation, evaluation, and I/O are excluded. Reused searches retain original component time and are not newly timed end-to-end runs.

Exact configurations, grids, switches, seeds, and acceptance rules are in the frozen source. Measurement generation and inversion use matching models. The simulations do not establish performance for unknown source count, arbitrary source phases, uncertain parameters, or unbalanced multiphase operation.

## Version history and licensing

The superseded settings ZIP was removed from the current tree; earlier commits retain it. The existing `LICENSE` is preserved. Absolute local paths inside archived metadata are historical provenance. The public wrapper resolves executable paths from the clone location.
