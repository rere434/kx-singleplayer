"""Only exact, distinct status rows select separate actual group dependencies.
The byte-level fixtures below do not claim to be rendered original assets."""
import os,sys,tempfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
from fx_prepare import status_dependencies
from import_assets import FX_RECIPE_TABLES
HEAD='dwSkillID\tstrStatusEffect\tstrEventEffect\tdwTurnAmount\n'
ROWS=['20002401\tbuff_624\tmagic_200024\t2\n','40000101\tbuff_542\tbeat_300\t3\n','30002701\tmagic_300027_sta\tNULL\t2\n','30002801\tmagic_300028_sta\tNULL\t2\n']
def main():
 with tempfile.TemporaryDirectory(prefix='kx-status-recipe-') as d:
  root=Path(d);p=root/'ini/sdb_tsv/SkillStatus.tsv';p.parent.mkdir(parents=True)
  def put(rows=ROWS,head=HEAD):p.write_text(head+''.join(rows),encoding='utf-8-sig')
  assert status_dependencies(root,set())=={}
  put()
  assert status_dependencies(root,{'400001'})=={'400001':['buff_542','beat_300']}
  assert status_dependencies(root,{'300027','300028'})=={'300027':['magic_300027_sta'],'300028':['magic_300028_sta']}
  assert len(status_dependencies(root,set()))==4
  put(ROWS+['30007201\teud_skill_sy_2\tNULL\t3\n','30004201\tbuff_542\tNULL\t3\n'])
  assert status_dependencies(root,{'300072','300042'})=={'300072':['eud_skill_sy_2'],'300042':['buff_542']}
  families={'300067':('buff507',[2]*7+[3]*5),'300042':('buff_542',[3]*3+[4]*3+[5]*6),'300072':('Eud_Skill_sy_2',[3]*12)}
  all_ranks=[f'{sid}{i:02d}\t{group}\tNULL\t{turn}\n' for sid,(group,seq) in families.items() for i,turn in enumerate(seq,1)]
  put(all_ranks+['30004281\tbuff_542\tNULL\t5\n'])
  accepted=status_dependencies(root,set(families))
  assert len(accepted)==36 and not any('81' in key for key in accepted)
  assert all(accepted[sid if i==1 else sid+':'+str(i)]==[group.lower()] for sid,(group,seq) in families.items() for i in range(1,13))
  put([row.replace('30006704\tbuff507\tNULL\t2','30006704\tbuff507\tNULL\t3') for row in all_ranks]+[all_ranks[-1]])
  accepted=status_dependencies(root,set(families))
  assert len(accepted)==34 and '300067:4' not in accepted and '300072:12' not in accepted
  put([row.replace('30004212\tbuff_542\tNULL','30004212\tbuff_542\tbeat_301') for row in all_ranks])
  assert len(status_dependencies(root,set(families)))==35 and '300042:12' not in status_dependencies(root,set(families))
  # Each compound immortal curse independently owns all twelve three-turn.
  # No status may borrow from the ordinary shared artwork or another rank.
  compound={sid for sid in ('300101','300102','300103')}
  compound_rows=[f'{sid}{rank:02d}\tbuff507\tNULL\t3\n' for sid in sorted(compound) for rank in range(1,13)]
  put(compound_rows+['30010181\tbuff507\tNULL\t3\n'])
  actual=status_dependencies(root,compound)
  assert len(actual)==36 and all(v==['buff507'] for v in actual.values()) and '300101:81' not in actual
  put([r.replace('30010107\tbuff507\tNULL\t3','30010107\tbuff507\tNULL\t2').replace('30010204\tbuff507\tNULL\t3','30010204\tbuff507\tother\t3') for r in compound_rows]+[compound_rows[-1]])
  actual=status_dependencies(root,compound)
  assert len(actual)==33 and all(k not in actual for k in ('300101:7','300102:4','300103:12'))
  # Positive compound immortals are genuinely NULL for both independent
  # source status media fields, not a missing row or borrowed negative buff507.
  ally_compound={'200113','200114'}
  ally_rows=[f'{sid}{rank:02d}\tNULL\tNULL\t3\n' for sid in sorted(ally_compound) for rank in range(1,13)]
  put(ally_rows+['20011489\tNULL\tNULL\t3\n'])
  accepted=status_dependencies(root,ally_compound)
  assert len(accepted)==24 and all(v==[] for v in accepted.values()) and '200114:89' not in accepted
  put([r.replace('20011304\tNULL\tNULL\t3','20011304\tbuff507\tNULL\t3').replace('20011412\tNULL\tNULL\t3','20011412\tNULL\tNULL\t4') for r in ally_rows])
  accepted=status_dependencies(root,ally_compound)
  assert len(accepted)==22 and '200113:4' not in accepted and '200114:12' not in accepted
  charge_curse=[f'300005{i:02d}\tmagic505_2\tNULL\t{n}\n' for i,n in enumerate([2,2,2,3,3,4,4,5,5,5,5,5],1)]+[f'400020{i:02d}\tMagic400020_StatusLast\tNULL\t0\n' for i in range(1,13)]
  put(charge_curse+['40002089\tMagic400020_StatusLast\tNULL\t0\n'])
  accepted=status_dependencies(root,{'300005','400020'})
  assert len(accepted)==24 and '400020:89' not in accepted and all(accepted['400020' if i==1 else f'400020:{i}']==['magic400020_statuslast'] for i in range(1,13))
  put([r.replace('40002012\tMagic400020_StatusLast\tNULL\t0','40002012\tMagic400020_StatusLast\tNULL\t1').replace('30000504\tmagic505_2\tNULL\t3','30000504\tmagic505_2\tNULL\t2') for r in charge_curse]+[charge_curse[0]])
  accepted=status_dependencies(root,{'300005','400020'})
  assert len(accepted)==21 and not {'400020:12','300005:4','300005'}.intersection(accepted)
  ghost=[f'300012{i:02d}\tmagic512_2\tNULL\t{n}\n' for i,n in enumerate([2,2,2,3,3,4,4,5,5,5,5,5],1)]
  put(ghost)
  assert len(status_dependencies(root,{'300012'}))==12 and all(x==['magic512_2'] for x in status_dependencies(root,{'300012'}).values())
  put([r.replace('30001204\tmagic512_2\tNULL\t3','30001204\tmagic512_2\tNULL\t2') for r in ghost]+[ghost[-1]])
  d=status_dependencies(root,{'300012'})
  assert len(d)==10 and '300012:4' not in d and '300012:12' not in d
  put(ROWS+['20008301\tbuff_624\tmagic_200024\t2\n'])
  assert status_dependencies(root,{'200024','200083'})=={'200024':['buff_624','magic_200024'],'200083':['buff_624','magic_200024']}
  caps=['20000001\tmagic600_2\tNULL\t2\n','20000101\tmagic601_2\tNULL\t2\n','30000001\tmagic500_2\tNULL\t2\n','30000101\tmagic501_2\tNULL\t2\n']
  controls=['30002601\tMagic300526_StatusLast\tNULL\t2\n','30052601\tMagic300526_StatusLast\tNULL\t2\n','30007501\tmagic_300028_sta\tNULL\t3\n','30007601\tNULL\tNULL\t3\n']
  put(ROWS+controls)
  assert status_dependencies(root,{'300026','300075','300076','300526'})=={'300026':['magic300526_statuslast'],'300526':['magic300526_statuslast'],'300075':['magic_300028_sta'],'300076':[]}
  families={'300026':('magic300526_statuslast',[2,2,2,3,3,4,4,5,5,5,5,5]),'300526':('magic300526_statuslast',[2]*3+[3]*3+[4]*6),'300027':('magic_300027_sta',[2]*3+[3]*3+[4]*6),'300028':('magic_300028_sta',[2]*3+[3]*3+[4]*6),'300075':('magic_300028_sta',[3]*3+[4]*3+[5]*6),'300076':('NULL',[3]*3+[4]*3+[5]*6)}
  control_ranks=[f'{sid}{i:02d}\t{group}\tNULL\t{turn}\n' for sid,(group,seq) in families.items() for i,turn in enumerate(seq,1)]
  put(control_ranks)
  matched=status_dependencies(root,set(families))
  assert len(matched)==72 and all(matched[sid if i==1 else sid+':'+str(i)]==([group] if group!='NULL' else []) for sid,(group,seq) in families.items() for i in range(1,13))
  put([r.replace('30007612\tNULL','30007612\tmagic_300027_sta').replace('30002606\tmagic300526_statuslast\tNULL\t4','30002606\tmagic300526_statuslast\tNULL\t3') for r in control_ranks]+[control_ranks[12]])
  matched=status_dependencies(root,set(families))
  assert len(matched)==69 and not {'300076:12','300026:6','300526'}.intersection(matched)
  put(controls+[controls[3]])
  assert '300076' not in status_dependencies(root,set())
  put([controls[3].replace('NULL','magic_300027_sta',1)])
  assert '300076' not in status_dependencies(root,set())
  put(ROWS+caps)
  assert status_dependencies(root,{'200000','200001','300000','300001'})=={'200000':['magic600_2'],'200001':['magic601_2'],'300000':['magic500_2'],'300001':['magic501_2']}
  extra=['20000012\tmagic600_2\tNULL\t5\n','20000103\tmagic601_2\tNULL\t2\n']
  put(extra)
  assert status_dependencies(root,{'200000','200001'})=={'200000:12':['magic600_2'],'200001:3':['magic601_2']}
  put(extra+[extra[0],extra[1].replace('20000103','20000107')])
  assert status_dependencies(root,set())=={'200001:3':['magic601_2']}
  newrows=['30000012\tmagic500_2\tNULL\t5\n','30000108\tmagic501_2\tNULL\t5\n','20011512\tNULL\tNULL\t3\n']
  put(newrows)
  assert status_dependencies(root,{'300000','300001','200115'})=={'300000:12':['magic500_2'],'300001:8':['magic501_2'],'200115:12':[]}
  put(newrows+[newrows[0],newrows[1].replace('30000108','30000107'),newrows[2].replace('20011512','20011511').replace('NULL','magic500_2')])
  assert status_dependencies(root,set())=={'300001:8':['magic501_2'],'200115:12':[]}
  put(caps+[caps[3]])
  assert '300001' not in status_dependencies(root,set()) and len(status_dependencies(root,set()))==3
  good_grade=['20000712\tbuff_607\tNULL\t5\n','20002412\tbuff_624\tmagic_200024\t5\n','20008303\tbuff_624\tmagic_200024\t2\n']
  put(ROWS+good_grade)
  assert status_dependencies(root,{'200007','200024','200083'})=={'200024':['buff_624','magic_200024'],'200007:12':['buff_607'],'200024:12':['buff_624','magic_200024'],'200083:3':['buff_624','magic_200024']}
  put(ROWS+good_grade+[good_grade[1]])
  assert '200024:12' not in status_dependencies(root,set()) and '200024' in status_dependencies(root,set())
  put(ROWS+[good_grade[1].replace('magic_200024','magic_200024_5')])
  assert '200024:12' not in status_dependencies(root,set()) and '200024' in status_dependencies(root,set())
  attr=['20000901\tmagic609_2\tNULL\t2\n','30001012\tmagic510_2\tNULL\t5\n','30001105\tmagic511_2\tNULL\t3\n']
  put(ROWS+attr)
  assert status_dependencies(root,{'200009','300010','300011'})=={'200009':['magic609_2'],'300010:12':['magic510_2'],'300011:5':['magic511_2']}
  put(attr+[attr[1]])
  assert '300010:12' not in status_dependencies(root,set()) and '300011:5' in status_dependencies(root,set())
  dots=['30004301\tmagic_300043_sta\tNULL\t2\n','30004312\tmagic_300043_sta\tNULL\t5\n','50000606\tmagic_406_ground\tNULL\t2\n','50000607\tmagic_406_ground\tNULL\t3\n']
  put(dots)
  assert status_dependencies(root,{'300043','500006'})=={'300043':['magic_300043_sta'],'300043:12':['magic_300043_sta'],'500006:6':['magic_406_ground'],'500006:7':['magic_406_ground']}
  put(dots[:2]+[dots[2].replace('\t2\n','\t3\n')]+[dots[3].replace('NULL','beat_shot')])
  assert status_dependencies(root,set())=={'300043':['magic_300043_sta'],'300043:12':['magic_300043_sta']}
  put(dots+[dots[3]])
  assert '500006:7' not in status_dependencies(root,set())
  tigers=['40000102\tbuff_542\tbeat_300\t3\n','40000112\tbuff_542\tbeat_300\t3\n']
  put(ROWS+tigers)
  assert status_dependencies(root,{'400001'})=={'400001':['buff_542','beat_300'],'400001:2':['buff_542','beat_300'],'400001:12':['buff_542','beat_300']}
  put(ROWS+[tigers[1].replace('beat_300','beat_301_5')])
  assert status_dependencies(root,{'400001'})=={'400001':['buff_542','beat_300']}
  put(ROWS+tigers+[tigers[1]])
  assert '400001:12' not in status_dependencies(root,set())
  put(ROWS+[ROWS[1]])
  assert '400001' not in status_dependencies(root,set()) and len(status_dependencies(root,set()))==3
  put(ROWS[:1]+[ROWS[1].replace('beat_300','beat_301')]+ROWS[2:])
  assert '400001' not in status_dependencies(root,set())
  put([ROWS[3].replace('NULL','arbitrary')])
  assert status_dependencies(root,set())=={}
  put(head=HEAD.replace('dwTurnAmount','dwSkillID'))
  assert status_dependencies(root,set())=={}
  put()
  q=p.with_name('skillstatus.tsv');p.rename(q);p=q
  assert len(status_dependencies(root,set()))==4
  if os.name!='nt':
   duplicate=q.with_name('SkillStatus.tsv');duplicate.write_bytes(q.read_bytes())
   try:status_dependencies(root,set());raise AssertionError('ambiguous path accepted')
   except ValueError:pass
   duplicate.unlink()
   q.rename(duplicate.with_name('unrelated.tsv'));q.symlink_to('unrelated.tsv')
   try:status_dependencies(root,set());raise AssertionError('linked file accepted')
   except ValueError:pass
  assert 'ini/sdb_tsv/skillstatus.tsv' in FX_RECIPE_TABLES
 print('STATUS_RECIPE_PASS exact/selected/duplicate/changed/header/case/link/fingerprint')
if __name__=='__main__':main()
