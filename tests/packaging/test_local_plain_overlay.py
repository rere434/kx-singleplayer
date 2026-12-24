"""No client payload is bundled. Run the ordinary Prepare CLI with --private-sample
to test two already-readable TSVs and read-only supplementary art in a temp fixture.
"""
import argparse,hashlib,json,os,shutil,subprocess,sys,tempfile
from pathlib import Path
HERE=Path(__file__).resolve().parents[2];sys.path.insert(0,str(HERE/'tools'))
import import_assets,prepare_local,plain_config
def put(p,raw):
 p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw);return p
def h(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main():
 cli=argparse.ArgumentParser(description=__doc__);cli.add_argument('--private-sample',type=Path);user=cli.parse_args().private_sample
 with tempfile.TemporaryDirectory(prefix='kx-plain-prepare-') as tmp:
  t=Path(tmp);r=t/'resource';out=t/'data';o=r/'ini_明文';b=r/'ini'
  rel='sdb_tsv/MagicType.tsv';sk='sdb_tsv/SkillStatus.tsv'
  orig=put(b/rel,b'example placeholder\n');base=put(b/sk,b'dwSkillID\tstrStatusName\n');put(b/'RoleCreateX.dat',b'opaque fixture, metadata only')
  put(r/'map/fixture.scene',b'test map inventory only');put(r/'ani/fixture.ani',b'[Demo]\nCount=0\n');(r/'c3/effect').mkdir(parents=True);put(r/'version.dat',b'5670')
  v=put(o/rel,b'prepared\n')
  def catalog():
   assert import_assets.scan(r,out/'scan')['ok'];return json.loads((out/'scan/catalog.json').read_text())
  j=catalog();d=prepare_local.recipe_catalog(j)
  assert d==prepare_local.live_recipes(r)
  k=('ini/'+rel).casefold(); assert d[k][0]=='ini_明文/'+rel and ('ini/'+rel) in j['entries'] and ('ini_明文/'+rel) in j['entries']
  assert j['entries']['ini/RoleCreateX.dat']['parse']=='opaque' and 'sha256' not in j['entries']['ini/RoleCreateX.dat']
  assert d['ini/'+sk.lower()][0]=='ini/'+sk
  old=v.stat();v.write_bytes(b'changed!\n');os.utime(v,ns=(old.st_atime_ns,old.st_mtime_ns))
  assert prepare_local.recipe_catalog(catalog())[k][1]!=d[k][1]
  try:prepare_local.verify_recipes(r,d)
  except ValueError:pass
  else:raise AssertionError('changed effective file retained old ready status')
  origsha=h(orig);v.unlink();assert plain_config.choose(r,'ini/'+rel)==orig
  if os.name!='nt':
   v.symlink_to(orig)
   try:plain_config.choose(r,'ini/'+rel)
   except ValueError:pass
   else:raise AssertionError('external links accepted')
   v.unlink();v.mkdir()
   try:plain_config.choose(r,'ini/'+rel)
   except ValueError:pass
   else:raise AssertionError('directory treated as absent and fell through')
   v.rmdir();v.write_bytes(b'case1');other=put(o/rel.lower(),b'case2')
   try:plain_config.choose(r,'ini/'+rel)
   except ValueError:pass
   else:raise AssertionError('ambiguous duplicate accepted')
   other.unlink()
  if user:
   for name in (rel,sk):put(o/name,(user/'ini'/name).read_bytes())
   immutable={p:h(p) for p in (o/rel,o/sk,orig,base)}
   cmd=[sys.executable,'-B',str(HERE/'tools/prepare_local.py'),'--root',str(r),'--supplement',str(user/'c3/effect'),'--data-dir',str(out/'game'),'--fx-cache',str(t/'fx'),'--skills','600006','--portable']
   def real():
    res=subprocess.run(cmd,capture_output=True,text=True)
    if res.returncode:raise AssertionError((res.returncode,res.stdout[-1300:],res.stderr[-1300:]))
    return json.loads(res.stdout.splitlines()[-1])
   ans=real();assert ans['ok'] and ans['mode']=='prepared' and ans['coverage']['ready']>=2 and ans['fx_recipe_files'][k]=='ini_明文/'+rel and ans['fx_recipe_files']['ini/'+sk.lower()]=='ini_明文/'+sk
   assert real()['mode'] =='reused_verified'
   assert immutable=={p:h(p) for p in immutable}
   print('PRIVATE_REAL_PREPARED',ans['coverage'])
  assert h(orig)==origsha
 print('LOCAL_PLAIN_OVERLAY_PASS')
if __name__=='__main__':main()
