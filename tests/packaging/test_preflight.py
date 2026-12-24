"""Synthetic preflight tests, including the shipped preparation CLI. Resources are generated under a temporary folder."""
import hashlib,json,os,struct,subprocess,sys,tempfile
from pathlib import Path
P=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(P/'tools'))
def run(tool,*a):
    v=subprocess.run([sys.executable,'-B',str(P/'tools'/tool),*map(str,a)],capture_output=True)
    assert v.stdout, (v.returncode,v.stderr)
    return v.returncode,json.loads(v.stdout.splitlines()[-1])
def put(base,rel,data):
    p=base/rel;p.parent.mkdir(exist_ok=True,parents=True);p.write_bytes(data);return p
def catalogue(r):
    return {p.relative_to(r).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in r.rglob('*') if not p.is_symlink() and p.is_file()}
def fixture(r):
    import importlib.util
    s=importlib.util.spec_from_file_location('preflight',P/'tools/preflight_local.py');p=importlib.util.module_from_spec(s);s.loader.exec_module(p)
    dm=bytearray(294);struct.pack_into('<I',dm,0,1005);dm[8:24]=b'map/puzzle/x.pul';struct.pack_into('<II',dm,268,1,1)
    put(r,'map/map/x.dmap',dm)
    pu=bytearray(274);pu[:8]=b'PUZZLE2\0';pu[8:17]=b'ani/x.ani';struct.pack_into('<IIH',pu,264,1,1,1)
    put(r,'map/puzzle/x.pul',pu);put(r,'ani/x.ani',b'[Puzzle1]\r\nFrame0=data/x.dds\r\n')
    dds=bytearray(128);dds[:8]=b'DDS |\0\0\0';struct.pack_into('<II',dds,12,1,1);put(r,'data/x.dds',dds)
    for i in ('0001','0003','101','146','469','470'):
        for rel in p.pieces(i):put(r,rel,dds if rel.endswith('.dds') else b'MAXFILE C3 '+b'\0'*20)
    for i in ('1','2'):
        for ext,blob in (('dds',dds),('c3',b'MAXFILE C3 '+b'\0'*20)):put(r,'c3/3dbattle/6000/'+i+'.'+ext,blob)
    for n,keys in p.TABLES.items():put(r,'ini/sdb_tsv/'+n,'\t'.join(keys).encode()+b'\n')
    for d in ['music','sound']:put(r,d+'/x.wav',b'RIFF\0\0\0\0WAVE')
    (r/'c3/effect/skill').mkdir(parents=True)
def main():
    passed=[]
    def ok(x,n):assert x,n;passed.append(n)
    with tempfile.TemporaryDirectory() as t:
        d=Path(t);r=d/'中文 空格'/ 'input';r.mkdir(parents=True)
        def test(ro,id='x'):
            return run('preflight_local.py','--root',ro,'--map',id,'--json')
        e,v=test(r);ok(e==2 and v['source_class']=='empty_or_wrong_root','empty is distinct')
        f=put(r,'KX.exe',b'not a program');put(r,'assets.pak',b'test opaque bytes')
        e,v=test(r);ok(e==2 and v['source_class']=='installed_or_archived_layout','raw markers only, not opened')
        e,v=test(f);ok(e==2 and v['source_class']=='not_usable_directory','EXE as root declined')
        put(r,'ani/test.ani',b'[Foo]\nFrame0=data/a.png');put(r,'data/a.png',b'mock')
        e,v=run('prepare_local.py','--root',r,'--check-only','--data-dir',d/'idx')
        ok(e==0 and v['ok'],'actual Prepare --check-only accepts indexable data without game dependencies')
        e,v=run('prepare_local.py','--root',r,'--data-dir',d/'idx')
        ok(e==2 and not v['ok'] and not (d/'idx/connection.json').exists(),'actual Prepare rejects missing MagicType, preserves settings')
        e,v=test(r);ok(e==2 and v['source_class']=='no_supported_loose_inputs','preflight does not credit indexable placeholders')
        fixture(r);before=catalogue(r)
        e,v=test(r);ok(e==0 and v['source_checks']['tested_worlds'][0]['grade']=='tile_headers_present','bounded loose recipe markers accepted, not gameplay proof')
        e,v=test(r.parent);ok(e==2 and v['source_class']=='parent_of_loose_root','one-level input wrapper')
        ok(before==catalogue(r),'preflight changes no source bytes')
        ext=d/'new location'/'input';ext.parent.mkdir();r.rename(ext);r=ext
        e,v=test(r);ok(e==0,'relocated identical input (no old drive path dependency)')
        f=r/'ini/sdb_tsv/MagicType.tsv';out=r/'ini_明文/sdb_tsv/MagicType.tsv';out.parent.mkdir(parents=True);f.rename(out)
        e,v=test(r);ok(e==0 and v['source_checks']['tables']['MagicType.tsv']=='header_present' and v['source_checks']['table_files']['MagicType.tsv'].startswith('ini_明文/'),'effective prepared table, not a request to copy')
        f.write_bytes(b'bad\n');e,v=test(r);ok(v['source_checks']['tables']['MagicType.tsv']=='header_present','base cannot shadow prepared file');out.write_bytes(b'bad\n');e,v=test(r);ok(v['source_checks']['tables']['MagicType.tsv']=='unsupported_header','invalid explicit overlay not silently ignored')
        put(r,'data/x.dds',b'bad');e,v=test(r);m=v['source_checks']['tested_worlds'][0];ok(e==1 and m['layers'][0]['with_image_header']==0 and m['grade']=='tile_images_incomplete','corrupt DDS not counted')
        put(r,'ani/x.ani',b'[Puzzle1]\nFrame0=../out.dds');e,v=test(r);ok(v['source_checks']['tested_worlds'][0]['layers'][0]['with_image_header']==0,'external/traversal reference refused')
        put(r,'map/puzzle/x.pul',b'bad');e,v=test(r);ok(v['source_checks']['tested_worlds'][0]['grade']=='layout_incomplete','unsupported PUL')
        e,v=test(d/'missing');ok(e==2,'missing path')
        if os.name!='nt':
            rr=d/'link';rr.symlink_to(r,target_is_directory=True);e,v=test(rr);ok(e==2,'linked root refused')
            q=r/'other';q.write_bytes(b'[Puzzle1]');p=r/'ani/other.ani';p.symlink_to(q)
            put(r,'map/MAP/unused.dmap',b'x')
            e,v=test(r);ok(v['warnings']['case_conflicts'],'ambiguous directory flagged')
    print(json.dumps({'passed':len(passed),'cases':passed}));return 0
if __name__=='__main__':sys.exit(main())
