"""Python 3 fixtures only; no game files required. Pass --godot BIN to exercise the actual engine scanner."""
import argparse,hashlib,json,os,shutil,struct,subprocess,sys,tempfile,zlib
from pathlib import Path
P=Path(__file__).resolve().parents[2]
cli=P/'tools/import_assets.py'
def put(p,data):
 p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data);return p
def png():
 def ch(t,data):return struct.pack('>I',len(data))+t+data+struct.pack('>I',zlib.crc32(t+data)&0xffffffff)
 return b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',1,1,8,2,0,0,0))+ch(b'IDAT',zlib.compress(b'\0\xff\x66\x77'))+ch(b'IEND',b'')
def sig(p):
 return [(f.relative_to(p).as_posix(),f.stat().st_size,f.stat().st_mtime_ns,hashlib.sha256(f.read_bytes()).hexdigest()) for f in sorted(p.rglob('*')) if f.is_file() and not f.is_symlink()]
def main():
 arg=argparse.ArgumentParser();arg.add_argument('--godot');arg.add_argument('--sample');a=arg.parse_args()
 with tempfile.TemporaryDirectory(prefix='kx-m0-') as w:
  base=Path(w);src=base/'中文 盘A'/'源 目录';out=base/'用户 缓存';checks=[]
  def test(label,cond):
   assert cond,label
   checks.append(label)
  def run(source=src,folder=out,force=False):
   r=subprocess.run([sys.executable,str(cli),'--root',str(source),'--out',str(folder)]+(['--force'] if force else []),capture_output=True,text=True)
   return r.returncode,json.loads(r.stdout)
  def godot(source,rel):
   cmd=[a.godot,'--headless','--path',str(P),'--script','res://tests/index/godot_catalog_probe.gd','--',str(source),rel]
   env=dict(os.environ);env['XDG_DATA_HOME']=str(base/'xdg');env['GODOT_SILENCE_ROOT_WARNING']='1'
   j=subprocess.run(cmd,capture_output=True,text=True,env=env,timeout=150)
   match=[ln.split(' ',1)[1] for ln in j.stdout.splitlines() if ln.startswith('CATALOG_RESULT ')]
   assert j.returncode==0 and match,(j.returncode,j.stdout,j.stderr)
   return json.loads(match[-1])
  test('missing root',run()[1]['status']=='missing_root')
  src.mkdir(parents=True);test('empty root',run()[1]['status']=='empty_root')
  put(src/'not-game.txt',b'not an input');test('wrong root',run()[1]['status']=='wrong_root')
  p=put(src/'data/素材/像素.PNG',png());put(src/'ani/test.ani',('[Show]\nFrame0=Data/素材/像素.png\nFrame1=Data/missing.dds\nFrame2=../../private.png\n').encode('gb18030'))
  put(src/'c3/metadata.dat',b'not a table');put(src/'data/no.py',b'raise RuntimeError("must not run")')
  put(src/'version.dat',b'5670\r\n');put(src/'ini/units.tsv',b'id\tname\n1\tunit\n')
  put(src/'data/invalid.png',b'not an image');un=put(base/'external_only.dds',b'no');has_link=True
  try:(src/'data/escape.dds').symlink_to(un)
  except OSError:has_link=False
  old=sig(src);code,first=run();idx=json.loads((out/'catalog.json').read_text())
  test('valid Chinese and spaces',code==0 and first['status']=='ok' and first['version']=='5670')
  test('dimensions, not gameplay',idx['entries']['data/素材/像素.PNG']['size_px']==[1,1] and first['counts']['gameplay_verified']==0)
  test('GB18030 and exact relative dependencies',idx['entries']['ani/test.ani']['encoding']=='gb18030' and first['counts']['dependencies']=={'available':1,'missing':1})
  test('opaque binary and input script not read',all('sha256' not in idx['entries'][f] for f in ('c3/metadata.dat','data/no.py')))
  test('invalid image diagnosed',idx['entries']['data/invalid.png']['parse']=='invalid_or_unknown_header')
  if has_link:test('source symlink not followed','data/escape.dds' not in idx['entries'])
  test('no absolute resource paths',all(not Path(k).is_absolute() and '\\' not in k for k in idx['entries']))
  test('no source writes',old==sig(src));test('positive warm cache',run()[1]['cache']['reused']==first['counts']['files'])
  put(src/'ini/units.tsv',b'id\tname\n1\tchanged\n');c=run()[1]['cache'];test('one changed file reparsed',c['scanned']==1 and c['reused']==first['counts']['files']-1)
  (src/'data/invalid.png').unlink();c=run()[1]['cache'];test('deleted row removed',c['deleted']==1)
  put(src/'version.dat',b'5671\r\n');c=run()[1]['cache'];test('new version invalidates warm data','reused' not in c and c['previous_invalidated']==1)
  alt=base/'移动到 盘B'/'资源';shutil.copytree(src,alt,symlinks=True);c=run(alt)[1]['cache'];test('changed root rechecks bytes',c.get('previous_invalidated')==1 and 'reused' not in c)
  test('missing old root never silently cached',run(base/'不存在')[1]['status']=='missing_root')
  test('force reread',run(alt,force=True)[1]['cache']['scanned']>=1)
  test('output inside source rejected',run(alt,alt/'report')[1]['status']=='invalid_output_or_io' and not (alt/'report').exists())
  if a.godot:
   g=godot(alt,'DATA/素材/像素.png');test('Godot46 real root + case lookup',g['ok'] and g['resolved'] and not g['unsafe_resolved'] and not g['stale_resolved'])
   for folder,expected in [(base/'Nope','missing_root'),(base/'empty','empty_root'),(base/'wrong','wrong_root')]:
    if expected!='missing_root':folder.mkdir()
    if expected=='wrong_root':put(folder/'note',b'random')
    test('Godot '+expected,godot(folder,'data/x.png')['status']==expected)
  dupe=alt/'data/素材/像素.png'
  if not dupe.exists():
   put(dupe,png());s=run(alt)[1];test('colliding paths explicit and not auto-bound',s['counts']['dependencies'].get('ambiguous')==1)
   if a.godot:
    g=godot(alt,'DATA/素材/像素.png');test('Godot collision ambiguous',bool(g['collision_keys']) and not g['resolved'])
  if a.godot and a.sample:
   g=godot(Path(a.sample).resolve(),'music/BGM-Battle-Boss.ogg');test('Godot actual source file exists',g['resolved'] and g['files']>1000);print('SAMPLE',json.dumps(g,ensure_ascii=False))
  print(json.dumps({'passed':len(checks),'checks':checks},ensure_ascii=False,indent=2))
if __name__=='__main__': main()
