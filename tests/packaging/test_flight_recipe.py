"""Original flight direct-group references, not trajectory interpretations."""
import os,sys,tempfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
from fx_prepare import flight_dependencies
from import_assets import FX_RECIPE_TABLES
R="[2]\nAmount=2\ncharharb_arrow 0 50 0 0 1002 Abdication 0 50\ncharharb_arrow 50 100 0 0 1003 Abdication 0 50\n"
def main():
 with tempfile.TemporaryDirectory(prefix="kx-flight-recipe-") as d:
  root=Path(d);p=root/'ini/flyeffect.ini';p.parent.mkdir()
  assert flight_dependencies(root,{'2'})=={}
  def put(s):p.write_text(s,encoding='utf-8-sig')
  put(R)
  assert flight_dependencies(root,{'2'})=={'2':['charharb_arrow']}
  assert flight_dependencies(root,{'1'})=={}
  put(R+R);assert flight_dependencies(root,{'2'})=={}
  put(R.replace('Amount=2','Amount=3'));assert flight_dependencies(root,{'2'})=={}
  put(R.replace('charharb_arrow','../unsafe'));assert flight_dependencies(root,{'2'})=={}
  put(R.replace('Abdication','Unknown'));assert flight_dependencies(root,{'2'})=={}
  put(R.replace('1002','wrong'));assert flight_dependencies(root,{'2'})=={}
  put(R);q=p.with_name('FlyEffect.ini');p.rename(q);p=q
  assert flight_dependencies(root,{'2'})=={'2':['charharb_arrow']}
  if os.name!='nt':
   a=q.with_name('flyeffect.ini');a.write_bytes(q.read_bytes())
   try:flight_dependencies(root,{'2'});raise AssertionError('duplicate accepted')
   except ValueError:pass
   a.unlink();q.rename(a.with_name('other.ini'));q.symlink_to('other.ini')
   try:flight_dependencies(root,{'2'});raise AssertionError('link accepted')
   except ValueError:pass
  assert 'ini/flyeffect.ini' in FX_RECIPE_TABLES
 print('FLIGHT_RECIPE_PASS exact selected groups, invalid/ambiguous/linked records rejected')
if __name__=='__main__':main()
