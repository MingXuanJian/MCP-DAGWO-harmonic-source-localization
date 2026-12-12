"""Download and verify all complete, unmodified publication data archives."""
from pathlib import Path,PurePosixPath
from zipfile import ZipFile
import argparse,hashlib,json,shutil,urllib.request

root=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser();parser.add_argument('--cache',type=Path,default=root/'.data-downloads');args=parser.parse_args()
cache=args.cache.resolve();cache.mkdir(parents=True,exist_ok=True)
spec=json.loads((root/'data/release_assets.json').read_text(encoding='utf-8'))
sha=lambda p:hashlib.file_digest(p.open('rb'),'sha256').hexdigest()
for a in spec['assets']:
    archive=cache/a['name']
    if not archive.is_file() or archive.stat().st_size!=a['bytes'] or sha(archive)!=a['sha256']:
        temporary=archive.with_suffix('.zip.part')
        print('Downloading',a['name'],flush=True)
        request=urllib.request.Request(a['download_url'],headers={'User-Agent':'MCP-DAGWO-data-downloader'})
        with urllib.request.urlopen(request,timeout=120) as src,temporary.open('wb') as dst:shutil.copyfileobj(src,dst,1024*1024)
        assert temporary.stat().st_size==a['bytes'] and sha(temporary)==a['sha256'],a['name']
        temporary.replace(archive)
    with ZipFile(archive) as z:
        for member in z.infolist():
            relative=PurePosixPath(member.filename)
            assert not relative.is_absolute() and '..' not in relative.parts
            assert relative.parts[:2]==('04_RESULTS','FORMAL')
            target=root.joinpath(*relative.parts);target.parent.mkdir(parents=True,exist_ok=True)
            with z.open(member) as src,target.open('wb') as dst:shutil.copyfileobj(src,dst,1024*1024)
    print('Verified and extracted',a['name'],flush=True)
print('Run: python scripts/verify_repository.py --require-full-data')
