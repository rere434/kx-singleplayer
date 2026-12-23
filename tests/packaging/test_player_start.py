"""No external dependencies, network, real game/engine script or player save."""
import importlib.util,json,os,subprocess,sys,tempfile
from pathlib import Path
HERE=Path(__file__).resolve().parent
P=HERE.parents[1]
spec=importlib.util.spec_from_file_location("kx_synthetic",HERE/"test_preflight.py")
fixture=importlib.util.module_from_spec(spec);spec.loader.exec_module(fixture)
def run(*args,env=None):
    proc=subprocess.run([sys.executable,'-B',str(P/'tools'/'prepare_local.py'),*map(str,args)],capture_output=True,env=env,timeout=30)
    return proc.returncode,json.loads(proc.stdout.splitlines()[-1])
def main():
    passed=[]
    def ok(v,k):
        if not v:raise AssertionError(k)
        passed.append(k)
    with tempfile.TemporaryDirectory(prefix='KX M9 ') as t:
        d=Path(t);r=d/'Dropbox 中文 [本机]'/'游戏版本 5670'/'游戏版本 5670'
        r.mkdir(parents=True);home=d/'隔离配置';home.mkdir();cache=d/'技能 缓存';env=dict(os.environ,HOME=str(home),APPDATA=str(home),XDG_DATA_HOME=str(home))
        def diag(root,*args):return run('--doctor','--root',root,*args,env=env)
        e,empty=diag(r);ok(e==2 and empty['source_class']=='empty_or_wrong_root' and empty['player_start'][0]['feature']=='原创练习场','empty still identifies real training option')
        fixture.fixture(r)
        j=json.dumps({'version':1,'routes':{'1:1':{}},'groups':{'source_yes':{'src':'atlases/a.webp'},'not_recovered':{'status':'missing'}}})
        before=fixture.catalogue(r)
        e,v=diag(r.parent);ok(e==2 and v['source_class']=='parent_of_loose_root' and r.name in v['next'][0],'same-name double wrapper reported')
        e,v=diag(r/'map');ok(e==2 and v['source_class']=='inside_resource_subfolder','too deep: map subfolder has precise fix')
        e,v=diag(r/'data');ok(e==2 and v['source_class']=='inside_resource_subfolder','too deep: data subfolder')
        e,v=diag(r);ok(e==1 and v['fx_cache']['state']=='not_checked' and v['source_checks']['fx_cache_baked'] is None,'no cache path supplied is unknown not false')
        e,v=diag(r,'--fx-cache',cache);ok(e==1 and v['fx_cache']['state']=='missing','explicit missing cache is distinguished')
        fixture.put(cache,'effects.json',b'{');e,v=diag(r,'--fx-cache',cache);ok(v['fx_cache']['state']=='manifest_invalid','malformed cache is not ready')
        (cache/'effects.json').write_text(j)
        e,v=diag(r,'--fx-cache',cache);ok(v['fx_cache']['state']=='atlas_incomplete' and v['fx_cache']['groups_with_atlas']==1 and v['fx_cache']['atlas_headers_present']==0,'missing atlas distinct from signed source')
        fixture.put(cache,'atlases/a.webp',b'RIFF\x0c\0\0\0WEBPVP8 test');e,v=diag(r,'--fx-cache',cache)
        ok(v['fx_cache']['state']=='declared_atlas_headers_present' and v['fx_cache']['declared_groups']==2 and v['fx_cache']['atlas_headers_present']==1,'one of two groups declares a file; checks header only')
        fixture.put(cache,'effects.json',j.replace('atlases/a.webp','../outside/a.webp').encode())
        e,v=diag(r,'--fx-cache',cache);ok(v['fx_cache']['atlas_headers_present']==0,'unsafe atlas reference is not opened')
        e,v=diag(r,'--skills','760023');ok(e==2 and not v['ok'],'read-only doctor rejects mixed prepare operation')
        ok(not any(home.iterdir()) and before==fixture.catalogue(r),'doctor never touched user home or source files')
        fixture.put(r,'ini/GameMap.dat',b'[1000]\r\nFile=map/map/centercity03.dmap\r\n');e,v=diag(r)
        ok(v['source_checks']['city_scene']['map']=='centercity03' and v['source_checks']['city_scene']['map_grade']=='dmap_missing_or_unsupported','city map missing despite real-looking index record')
        fixture.put(r,'ini/GameMap.dat',b'[1000]\nFile=map/map/x.dmap\n');e,v=diag(r)
        ok(v['source_checks']['city_scene']['map_grade']=='tile_headers_present' and 'NPC' in next(f['action'] for f in v['player_start'] if f['feature']=='仙隐城'),'city tile headers do not imply NPCs or gameplay')
        fixture.put(r,'ini/GameMap.dat',b'[1000]\nFile=map/map/x.dmap\n[1000]\nFile=map/map/y.dmap\n');e,v=diag(r)
        ok(v['source_checks']['city_scene']['map_grade']=='mapping_unavailable','ambiguous city map 1000 not guessed')
        if os.name!='nt':
            z=d/'坏链接';z.symlink_to(cache,target_is_directory=True);e,v=diag(r,'--fx-cache',z)
            ok(v['fx_cache']['state']=='location_unavailable','cache directory links never followed')
        c=(P/'Start-Windows.cmd').read_text().lower();ps=(P/'tools/launch_windows.ps1').read_text().lower();pr=(P/'Prepare-Local.cmd').read_text().lower()
        ok('set "kxrc=%errorlevel%"' in c and 'if "%~1"=="" pause' in c and 'exit /b %kxrc%' in c,'STATIC CMD: args do not pause and child exit retained')
        ok('"%~dp0tools\\launch_windows.ps1" %*' in c and 'disableDelayedExpansion'.lower() in c and '-executionpolicy bypass' not in c,'STATIC CMD: quoted local launcher, no execution policy bypass')
        ok('kxoffline.pck' in ps and ps.index('kxoffline.pck')<ps.index('& $localexe --'),'STATIC PS: EXE plus PCK checked before game')
        ok('-literalpath' in ps and '-commandtype application' in ps and '"--asset-root="+$assetroot' in ps,'STATIC PS: literal paths and one argument per resource root')
        ok('if($nopicker){exit 2}' in ps and "godot 4.6" in ps,'STATIC PS: optional non-interactive engine check')
        ok('"%~dp0tools\\prepare_local.py" %*' in pr and 'sys.version_info[:2] < (3,10)' in pr,'STATIC Prepare: version and quoted pass-through')
        print(json.dumps({'passed':len(passed),'cases':passed,'windows':'static contracts only'},ensure_ascii=False))
if __name__=='__main__':main()
