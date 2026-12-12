"""Verify frozen code, raw file hashes and CSV coverage (Python 3.11+)."""
from pathlib import Path
from collections import Counter
import argparse,csv,hashlib,json

root=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser();parser.add_argument('--require-full-data',action='store_true');args=parser.parse_args()
sha=lambda p:hashlib.file_digest(p.open('rb'),'sha256').hexdigest()
frozen=root/'07_RUN_SCRIPTS/CONTINUED_GUARD_RERUN_20261124'
release=json.loads((frozen/'release.json').read_text(encoding='utf-8'))
assert release['ReleaseHash'].startswith('c036317b0d58')
for f in release['Files']:assert sha(frozen/f['Path'])==f['SHA256'],f['Path']
manifest=list(csv.DictReader((root/'data/raw_files_manifest.csv').open(encoding='utf-8',newline='')))
missing=[]
for row in manifest:
    p=root/row['path']
    if not p.exists():missing.append(row['path']);continue
    assert p.stat().st_size==int(row['bytes']),row['path']
    assert sha(p)==row['sha256'],row['path']
if args.require_full_data:assert not missing,f'{len(missing)} files missing; use download_data.py first.'
count=0;groups=Counter()
for p in sorted((root/'04_RESULTS/FORMAL').rglob('raw.csv')):
    with p.open(encoding='utf-8-sig',newline='') as fp:
        for r in csv.DictReader(fp):
            count+=1;groups[(p.relative_to(root).as_posix(),r['Condition'],r['Method'],r.get('Policy',''))]+=1
assert count==15060 and len(groups)==502,(count,len(groups))
assert all(v==30 for v in groups.values())
print(json.dumps({'frozen_files_verified':len(release['Files']),'manifest_files':len(manifest),'available_files_verified':len(manifest)-len(missing),'missing_large_archive_files':len(missing),'method_rows':count,'method_condition_groups':len(groups),'all_group_sizes':30,'full_data_verified':not missing},indent=2))
