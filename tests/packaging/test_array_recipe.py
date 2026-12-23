"""Exact original array group discovery, not original arrangement rendering."""
import os,sys,tempfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
from fx_prepare import array_dependencies
from import_assets import FX_RECIPE_TABLES
R="[10000101]\nEffect1=lineup2-leaflatent1\nEffect2=LeafConcealed_persist1\nEffect3=LeafConcealed_disappear1\n"
def main():
 with tempfile.TemporaryDirectory(prefix="kx-array-recipe-") as d:
  root=Path(d);p=root/'ini/BattleArray.ini';p.parent.mkdir()
  assert array_dependencies(root,set())=={}
  def put(s):p.write_text(s,encoding="utf-8-sig")
  put(R+R.replace('10000101','10000112').replace('latent1','latent5').replace('persist1','persist5').replace('disappear1','disappear5'))
  assert array_dependencies(root,{"100001"})=={"100001:1":["lineup2-leaflatent1","leafconcealed_persist1","leafconcealed_disappear1"],"100001:12":["lineup2-leaflatent5","leafconcealed_persist5","leafconcealed_disappear5"]}
  assert array_dependencies(root,{"100705"})=={}
  put(R+R);assert array_dependencies(root,set())=={}
  put(R.replace('Effect2','Effect3'));assert array_dependencies(root,set())=={}
  put(R.replace('LeafConcealed_persist1','../wrong'));assert array_dependencies(root,set())=={}
  put(R.replace('Effect2=','Effect9='));assert array_dependencies(root,set())=={}
  put(R);q=p.with_name("battlearray.ini");p.rename(q);p=q
  assert len(array_dependencies(root,set()))==1
  if os.name!="nt":
   alt=q.with_name("BattleArray.ini");alt.write_bytes(q.read_bytes())
   try:array_dependencies(root,set());raise AssertionError("ambiguous accepted")
   except ValueError:pass
   alt.unlink();q.rename(q.with_name("other.ini"));q.symlink_to("other.ini")
   try:array_dependencies(root,set());raise AssertionError("link accepted")
   except ValueError:pass
  assert "ini/battlearray.ini" in FX_RECIPE_TABLES
 print("ARRAY_RECIPE_PASS exact original phase references only")
if __name__=="__main__":main()
