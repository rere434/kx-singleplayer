"""All writes go to a temporary duplicate of the user's resource root and a fresh slot. Never run client programs."""
import argparse, os, pathlib, shutil, stat, subprocess, tempfile
from local_map_browser import make
def skip_links_and_special(folder,names):
    # Regressions rename only the private copies; no inherited links to an owner project.
    skipped=[]
    for name in names:
        entry=pathlib.Path(folder)/name; info=entry.lstat()
        if stat.S_ISLNK(info.st_mode) or getattr(info,"st_file_attributes",0)&getattr(stat,"FILE_ATTRIBUTE_REPARSE_POINT",0) or not (stat.S_ISREG(info.st_mode) or stat.S_ISDIR(info.st_mode)):
            skipped.append(name)
    return skipped
def main():
    a=argparse.ArgumentParser();a.add_argument('--assets',required=True,type=pathlib.Path);a.add_argument('--godot',default='godot');a.add_argument('--supplement',type=pathlib.Path);a.add_argument('--rules',action='store_true')
    x=a.parse_args();project=pathlib.Path(__file__).resolve().parents[1]
    with tempfile.TemporaryDirectory(prefix='kx-custom-field-') as s:
        p=pathlib.Path(s);fixture=p/'src-fixture';make(fixture);root=p/'private-test';shutil.copytree(x.assets.resolve(),root,ignore=skip_links_and_special)
        for group in ('map','ani','data'):
            for f in (fixture/group).rglob('*'):
                if f.is_file():
                    out=root/f.relative_to(fixture)
                    if out.exists():raise RuntimeError('fixture collision: '+str(out))
                    out.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(f,out)
        args=['--asset-root='+str(root)]
        if x.supplement:args.append('--supplement-root='+str(x.supplement.resolve()))
        env=dict(os.environ,HOME=s,XDG_DATA_HOME=str(p/'data'),XDG_CONFIG_HOME=str(p/'cfg'),XDG_CACHE_HOME=str(p/'cache'))
        subprocess.run([x.godot,'--headless','--audio-driver','Dummy','--path',str(project),'--script',('tests/test_custom_field.gd' if x.rules else 'tests/custom_field_host.gd'),'--',*args],env=env,check=True,timeout=220)
if __name__=='__main__': main()
