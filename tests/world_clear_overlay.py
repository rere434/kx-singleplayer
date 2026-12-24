"""Synthetic opaque bytes are inert; checks only normal plaintext per-file lookup in a temporary tree."""
import argparse,os,shutil,subprocess,tempfile
from pathlib import Path
P=Path(__file__).resolve().parents[1]
def put(r,n,b):
 p=r/n;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b if isinstance(b,bytes) else b.encode());return p
def main():
 a=argparse.ArgumentParser();a.add_argument('--godot',default='godot');a.add_argument('--actual-source',type=Path);args=a.parse_args()
 with tempfile.TemporaryDirectory(prefix='kx-ini-overlay-') as t:
  r=Path(t);ext=r/'extra';put(r,'ini/GameMap.dat',b'\x00opaque');put(r,'ini/Questinfo.dat',b'\x00opaque')
  put(r,'INI_明文/gamemap.DAT','[1000]\nFile=map/map/centercity03.dmap\n')
  put(r,'INI_明文/questinfo.DAT','[quest_id:3752]\nName=First Local Quest\n')
  put(r,'ini/map.dat','1000 LocalTown');put(r,'ini/more.ini','[old]');put(r,'INI_明文/nested/options.ini','[option]')
  put(ext,'INI_明文/OnlySupp.ini','[ok]');put(ext,'ini/onlysupp.ini','[old]');put(r,'map/map/fixture.dmap','file')
  put(r,'INI_明文/map/map/fixture.dmap','not selected');put(r,'INI_明文/badbook.dat',b'\x00opaque');put(r,'ini/badbook.dat','[quest_id:3752]\nName=Do Not Pick')
  for n in ['linked.dat','ambig.dat','baddir.dat']:put(r,'ini/'+n,'must not select')
  put(r,'INI_明文/ambig.dat','first');put(r,'INI_明文/AMBIG.DAT','second')
  (r/'INI_明文/linked.dat').symlink_to(r/'ini/map.dat');(r/'INI_明文/linksub').symlink_to(r/'ini',target_is_directory=True);(r/'INI_明文/baddir.dat').mkdir()
  env=dict(os.environ,HOME=t,XDG_DATA_HOME=str(r/'userdata'),XDG_CONFIG_HOME=str(r/'config'),XDG_CACHE_HOME=str(r/'cache'))
  more=[]
  if args.actual_source:
   for n,as_n in [('GameMap.dat','gamemap.DAT'),('Questinfo.dat','questinfo.DAT')]:
    src=args.actual_source/'ini'/n
    if src.is_symlink() or not src.is_file():raise ValueError('Expected existing clear original in supplied sample root')
    shutil.copyfile(src,r/'INI_明文'/as_n)
   more=['--actual-guide']
  p=subprocess.run([args.godot,'--headless','--path',str(P),'-s','res://tests/world_clear_overlay.gd','--',str(r),str(ext),*more],env=env,timeout=110);return p.returncode
if __name__=='__main__':raise SystemExit(main())
