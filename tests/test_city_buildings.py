"""Small authored resources; never depend on private game files."""
import os,struct,sys,tempfile,unittest
from pathlib import Path
P=Path(__file__).resolve().parents[1];sys.path.insert(0,str(P/'tools'))
from city_buildings import audit,FIELDS
class Test(unittest.TestCase):
 def setUp(self):
  self.temp=tempfile.TemporaryDirectory();self.r=Path(self.temp.name)
  def write(name,data):
   p=self.r/name;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data if isinstance(data,bytes) else data.encode());return p
  self.write=write
  t='\t'.join(FIELDS)+'\n'+'1\t777\t2\t5\t6\t90\t2\t3\n'+'2\t222\t2\t12\t5\t0\t7\t8\n'
  self.write('ini/sdb_tsv/CityBuildingType.tsv',t)
  self.write('ini/terrainnpc.dat','not a valid plain source')
  self.terrain='[NpcType2]\nDir0=map/scene/front.scene\nDir4=map/scene/back.scene\n'
  self.write('ini_明文/terrainnpc.dat',self.terrain)
  self.write('ini/GameMap.dat','[777]\nFile=map/map/not-origin.dmap\n[90]\nFile=map/map/interior.dmap\n')
  self.write('map/map/not-origin.dmap',b'wont be read')
  blob=struct.pack('<I256s64s9i3i',1,b'ani/look.ani',b'part',5,-12,0,1,1,0,0,0,0,0,0,0)
  for s in ['front','back']:self.write('map/scene/'+s+'.scene',blob)
  self.write('ani/look.ani','[part]\nFrameAmount=1\nFrame0=data/map/scene/part.msk\n')
 def tearDown(self):self.temp.cleanup()
 def test_directions_and_interior_not_origin(self):
  x=audit(self.r);self.assertEqual(x['total_config_rows'],2);self.assertEqual(x['unique_appearance_states'],{'definition_parsed':2})
  self.assertEqual(x['sources'][1]['physical'],'ini_明文/terrainnpc.dat')
  self.assertEqual(x['interiors'][90]['state'],'declared_dmap_missing')
  self.assertEqual(x['interiors'][0]['state'],'no_declared_interior')
  self.assertNotIn(777,x['interiors']);self.assertNotIn('origin_map',x)
  d=audit(self.r,1,4);self.assertEqual(set(d['scenes']),{'map/scene/back.scene'})
  self.assertFalse(d['scenes']['map/scene/back.scene']['all_frame_files_present'])
  self.write('data/map/scene/part.msk',b'fixture');self.write('map/map/interior.dmap',b'data')
  d=audit(self.r,1,0);self.assertEqual(d['interiors'][90]['state'],'raw_dmap_present_not_play_verified')
  self.assertTrue(d['scenes']['map/scene/front.scene']['all_frame_files_present'])
 def test_ambiguous_bad_dirs_and_links(self):
  for bad in [self.terrain+'Dir0=map/scene/back.scene\n',self.terrain+'[NpcType2]\nDir0=map/scene/front.scene\n',self.terrain.replace('map/scene/front.scene','map/../front.scene')]:
   self.write('ini_明文/terrainnpc.dat',bad)
   self.assertEqual(audit(self.r,1,0)['direction_bindings'][2]['0']['state'],'missing_ambiguous_or_non_scene_direction')
  self.write('ini_明文/terrainnpc.dat',self.terrain)
  if os.name!='nt':
   (self.r/'map/scene/front.scene').unlink();(self.r/'map/scene/front.scene').symlink_to(self.r/'map/scene/back.scene')
   self.assertEqual(audit(self.r,1,0)['unique_appearance_states'],{'definition_missing_or_ambiguous':1})
 def test_cannot_fall_back_if_prepared_is_invalid(self):
  self.write('ini/terrainnpc.dat',self.terrain);self.write('ini_明文/terrainnpc.dat',b'\0')
  with self.assertRaises(ValueError):audit(self.r)
 def test_unknown_and_duplicate_table_id(self):
  with self.assertRaises(ValueError):audit(self.r,99,None)
  p=self.r/'ini/sdb_tsv/CityBuildingType.tsv';p.write_text(p.read_text()+'1\t333\t2\t2\t2\t0\t2\t2\n')
  with self.assertRaises(ValueError):audit(self.r)
if __name__=='__main__':unittest.main()
