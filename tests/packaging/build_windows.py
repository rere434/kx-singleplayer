"""Build a private-resource-free Windows export from an explicit source allowlist.
Does not execute the generated Windows program. Python 3, Godot 4.6 editor and installed Windows release templates needed."""
import argparse, hashlib, json, os, shutil, stat, struct, subprocess, sys, tempfile, zipfile
from pathlib import Path
HERE=Path(__file__).resolve().parent; PROJECT=HERE.parents[1]
DIRS='app audio fx game quests rules runtime units world'.split()
SRCEXT={'.gd','.uid','.tscn','.tres','.json','.csv','.gdshader','.gdshaderinc','.svg','.import'}
RESCHECK={'.gd','.tscn','.tres','.json','.gdshader'}
# Explicitly ship local-source preparation programs and documentation, not generated assets, caches, workbook/CSV data,
# links or arbitrary nested files. The frozen source manifest fingerprints both the engine-side and CLI sides.
SUPPORT=("Prepare-Local.cmd","tools/prepare_local.py","tools/import_assets.py","tools/fx_prepare.py","tools/fx_group_cache.py","tools/fx_admitted_rows.json","tools/plain_config.py","tools/scene_prepare.py",
         "tools/import_codex.py","tools/review_pet_bridge.py","tools/compare_resource_tree.py","tools/check_battle_slots.py","tools/audit_pet_candidates.py","tools/fx_baker/bake.py","tools/fx_baker/c3.py","tools/fx_baker/raster.cpp","tools/fx_baker/material_location.py","tools/fx_baker/scene_raster.cpp",
         "docs/local-setup.md","docs/scene-effects.md","docs/fx-incremental.md","docs/local-codex.md","fx/README.md","tools/preflight_local.py","docs/local-preflight.md")
EXPLICIT_BAKER={item for item in SUPPORT if item.startswith("tools/fx_baker/")}
def sha(f):
 v=hashlib.sha256()
 with f.open('rb') as h:
  while b:=h.read(2**20):v.update(b)
 return v.hexdigest()
def main():
 ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--godot',required=True);ap.add_argument('--work',required=True);ap.add_argument('--out',required=True);ap.add_argument('--xdg-data',help='Linux data root containing godot/export_templates/4.6.stable');args=ap.parse_args()
 dest=Path(args.out).expanduser().resolve();work=Path(args.work).expanduser().resolve()
 for path in (dest,work):
  if path==PROJECT or PROJECT in path.parents or path in PROJECT.parents:raise ValueError('work/output must be disjoint from the source tree')
  path.mkdir(parents=True,exist_ok=True)
 g=str(Path(args.godot).expanduser().resolve()); env=dict(os.environ);env['GODOT_SILENCE_ROOT_WARNING']='1'
 if args.xdg_data:env['XDG_DATA_HOME']=str(Path(args.xdg_data).expanduser().resolve())
 env['XDG_CONFIG_HOME']=str(work/'godot_config');env['XDG_CACHE_HOME']=str(work/'godot_cache')
 tmp=Path(tempfile.mkdtemp(prefix='godot-stage-',dir=work));art=tmp/'export';art.mkdir()
 helper_snapshot=Path(tempfile.mkdtemp(prefix='helpers-frozen-',dir=work));helper_hashes={}
 baker_dir=PROJECT/'tools/fx_baker'
 found={(b.relative_to(PROJECT)).as_posix() for b in baker_dir.iterdir() if b.is_file() and b.suffix.lower() in {'.py','.cpp','.h','.hpp','.c','.cc','.inl'}}
 if found!=EXPLICIT_BAKER:raise RuntimeError('fx_baker source list changed: inspect and update allowlist before packing '+str(found^EXPLICIT_BAKER))
 for rel in (*SUPPORT,'docs/windows-export.md'):
  f=PROJECT/rel
  if not f.is_file() or f.is_symlink():raise RuntimeError('Missing/linked helper: '+rel)
  d=helper_snapshot/rel;d.parent.mkdir(exist_ok=True,parents=True);shutil.copyfile(f,d);helper_hashes[rel]=sha(d)
 sources={}
 for root in DIRS:
  for f in (PROJECT/root).rglob('*'):
   if f.is_file() and not f.is_symlink() and f.suffix.lower() in SRCEXT:
    rel=f.relative_to(PROJECT);out=tmp/rel;out.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(f,out);sources[rel.as_posix()]=sha(out)
 for name in ('project.godot','export_presets.cfg'):
  shutil.copyfile(PROJECT/name,tmp/name);sources[name]=sha(tmp/name)
 def cmd(name,a):
  r=subprocess.run([g,*a],cwd=tmp,env=env,capture_output=True,text=True,timeout=360);(dest/(name+'.log')).write_text(r.stdout+'\n'+r.stderr)
  fatal=[s for s in (r.stdout+'\n'+r.stderr).splitlines() if 'SCRIPT ERROR:' in s or s.startswith('ERROR:')]
  if r.returncode or fatal:raise RuntimeError(name+' failed (see '+str(dest/(name+'.log'))+'): '+str(fatal[:5]))
  return r.stdout
 version=cmd('engine',['--version']).strip()
 if not version.startswith('4.6.stable.'):raise ValueError('expected Godot 4.6 stable; got '+version)
 cmd('import',['--headless','--path',str(tmp),'--import'])
 cmd('export',['--headless','--path',str(tmp),'--export-release','Windows Desktop',str(art/'KXOffline.exe')])
 exe=art/'KXOffline.exe';pck=art/'KXOffline.pck'
 if not exe.is_file() or not pck.is_file():raise RuntimeError('export did not produce exe and pck')
 f=exe.open('rb');head=f.read(64);f.seek(struct.unpack_from('<I',head,60)[0]);pe=f.read(6);f.close()
 if head[:2]!=b'MZ' or pe!=b'PE\0\0\x64\x86':raise ValueError('not a PE64 x86_64')
 req=sorted(k for k in sources if Path(k).suffix.lower() in RESCHECK)
 if 'app/codex_page.gd' not in req:raise RuntimeError('Missing codex page in project snapshot')
 rq=tmp/'pck-required.json';rq.write_text(json.dumps(req))
 report=cmd('pck-probe',['--headless','--main-pack',str(pck),'--script',str(HERE/'probe_pck.gd'),'--',str(rq),str(dest/'Godot-LICENSES.txt')])
 lines=[l[10:] for l in report.splitlines() if l.startswith('PCK_PROBE ')]
 data=json.loads(lines[-1]);assert sorted(data['loaded'])==req and not data['missing']
 for name in ('KXOffline.exe','KXOffline.pck'): shutil.copyfile(art/name,dest/name)
 j={'engine':version,'platform':'Linux host; exported for Windows x86_64; did not execute EXE','source_files':sources,'support_files':helper_hashes,'pck_probe':data,'output':{name:{'bytes':(dest/name).stat().st_size,'sha256':sha(dest/name)} for name in ('KXOffline.exe','KXOffline.pck')}}
 (dest/'export-manifest.json').write_text(json.dumps(j,indent=2,ensure_ascii=False)+'\n');print(json.dumps({k:j[k] for k in ('engine','platform','output')},ensure_ascii=False),flush=True);print(f"{len(req)} PCK resources loaded.",flush=True)
 shutil.copyfile(helper_snapshot/'docs/windows-export.md',dest/'先读我-Windows试玩说明.md')
 for name in SUPPORT:
  d=dest/name;d.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(helper_snapshot/name,d)
 for entry in ('tools/prepare_local.py','tools/import_codex.py','tools/import_assets.py','tools/preflight_local.py'):
  help_=subprocess.run([sys.executable,'-B',str(dest/entry),'--help'],cwd=dest,capture_output=True,text=True)
  if help_.returncode or 'usage:' not in help_.stdout.lower():raise RuntimeError('packaged CLI cannot start: '+entry)
 names=('KXOffline.exe','KXOffline.pck','export-manifest.json','Godot-LICENSES.txt','先读我-Windows试玩说明.md',*SUPPORT)
 with zipfile.ZipFile(dest/'KXOffline-Windows-x64.zip','w',zipfile.ZIP_DEFLATED,compresslevel=7) as z:
  for name in names:z.write(dest/name,name)
 with zipfile.ZipFile(dest/'KXOffline-Windows-x64.zip') as z:
  assert z.testzip() is None and tuple(z.namelist())==names
  for name in SUPPORT:assert hashlib.sha256(z.read(name)).hexdigest()==helper_hashes[name]
 print('ZIP', (dest/'KXOffline-Windows-x64.zip').stat().st_size,sha(dest/'KXOffline-Windows-x64.zip'),flush=True)
if __name__=='__main__':main()
