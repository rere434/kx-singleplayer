"""Source exact ordinal grid-trap rows and status independent; no phase assumption."""
import os,sys,tempfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
from fx_prepare import trap_dependencies,trap_columns,status_dependencies
from import_assets import FX_RECIPE_TABLES
def main():
 with tempfile.TemporaryDirectory(prefix='kx-trap-recipe-') as d:
  root=Path(d);p=root/'ini/TrapEffect.ini';p.parent.mkdir()
  assert trap_dependencies(root,set())=={}
  rows=[' '.join([sid,str(rank)]+trap_columns(sid,rank))+'\n' for sid in ['501224','501225'] for rank in range(1,10)]
  p.write_text(''.join(rows),encoding='utf-8-sig');actual=trap_dependencies(root,set())
  assert len(actual)==18 and actual['501224:1'][1]=='magic_501225_1' and actual['501224:4'][1]=='magic_501225_2' and actual['501224:9'][1]=='magic_501225_3' and all(row[3]=='NULL' for row in actual.values())
  assert len(trap_dependencies(root,{'501225'}))==9 and trap_dependencies(root,{'not-trap'})=={}
  p.write_text(''.join(rows+[rows[0]]),encoding='utf-8-sig');assert '501224:1' not in trap_dependencies(root,set()) and len(trap_dependencies(root,set()))==17
  p.write_text(rows[0].replace('magic_501225_1','other'),encoding='utf-8-sig');assert trap_dependencies(root,set())=={}
  p.write_text(rows[0].replace('NULL','../bad'),encoding='utf-8-sig');assert trap_dependencies(root,set())=={}
  p.write_text(rows[0].replace('501224 1','501224 10'),encoding='utf-8-sig');assert trap_dependencies(root,set())=={}
  p.write_text(rows[1].upper(),encoding='utf-8-sig');assert '501224:2' in trap_dependencies(root,set())
  if os.name!='nt':
   dup=p.with_name('trapeffect.ini');dup.write_bytes(p.read_bytes())
   try:trap_dependencies(root,set());raise AssertionError('ambiguous TrapEffect.ini accepted')
   except ValueError:pass
   dup.unlink()
   q=p.with_name('other.ini');p.rename(q);p.symlink_to(q.name)
   try:trap_dependencies(root,set());raise AssertionError('linked TrapEffect.ini accepted')
   except ValueError:pass
  status=root/'ini/sdb_tsv/SkillStatus.tsv';status.parent.mkdir()
  head='dwSkillID\tstrStatusEffect\tstrEventEffect\tdwTurnAmount\n'
  status.write_text(head+'50122401\tbuff504\tNULL\t1\n50122509\tmagic_406_ground\ttrample_mine1\t3\n',encoding='utf-8-sig')
  assert status_dependencies(root,{'501224','501225'})=={'501224':['buff504'],'501225:9':['magic_406_ground','trample_mine1']}
  assert 'ini/trapeffect.ini' in FX_RECIPE_TABLES
 print('TRAP_RECIPE_PASS exact original grade tuples, no invented ordinal group, independent status and fingerprint')
if __name__=='__main__':main()
