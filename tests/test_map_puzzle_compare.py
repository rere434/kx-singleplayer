import sys,tempfile,struct,unittest
from pathlib import Path
import numpy as np
from PIL import Image
P=Path(__file__).resolve().parents[1];sys.path.insert(0,str(P/'tools'))
from map_puzzle_compare import dmap_parts,evaluate,score
def authored(pic='puzzlesave/unknown.pux',tail=b'\0'*12):
 return struct.pack('<II260sII',1005,0,pic.encode(),1,1)+bytes(10)+tail
class Test(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.r=Path(self.tmp.name)
  for d in ['ini','ani','map/map','map/puzzle','data/map/puzzle','data/minimap']:(self.r/d).mkdir(parents=True)
  (self.r/'ini/GameMap.dat').write_text('[928]\nFile=map/map/example.dmap\n')
  (self.r/'ani/minimap.ani').write_text('[928]\nFrameAmount=1\nFrame0=data/minimap/notexample.png\n')
  (self.r/'map/map/example.dmap').write_bytes(authored())
  (self.r/'map/puzzle/unknown.pul').write_bytes(struct.pack('<8s256sIIH',b'PUZZLE2',b'ani/tiles.ani',1,1,0))
  (self.r/'ani/tiles.ani').write_text('[Puzzle0]\nFrameAmount=1\nFrame0=data/map/puzzle/source.png\n')
  a=np.random.default_rng(12345).integers(0,250,size=(128,128,3),dtype=np.uint8)
  self.img=Image.fromarray(a);self.path=self.r/'data/minimap/notexample.png'
  self.img.save(self.path);self.img.save(self.r/'data/map/puzzle/source.png')
 def tearDown(self):self.tmp.cleanup()
 def test_candidate_even_match_not_a_native_link(self):
  x=evaluate(self.r,928);self.assertEqual(x['status'],'strong_independent_bitmap_match')
  self.assertEqual(x['rgb_mae_0_255'],0);self.assertFalse(x['can_activate_or_warp'])
  self.assertEqual(x['reference_type'],'same_stem_unproven_PUX_candidate')
  self.img.transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(self.path);self.assertEqual(evaluate(self.r,928)['status'],'not_strong_visual_evidence')
 def test_no_visual_evidence_for_placeholder(self):
  Image.new('RGB',(128,128),'gray').save(self.path);self.assertEqual(evaluate(self.r,928)['status'],'cannot_compare')
  self.path.unlink();self.img.save(self.r/'data/minimap/example.png');self.assertIn('missing declared minimap',evaluate(self.r,928)['reason'])
 def test_original_tail_unknown_does_not_scan_fake_embedded_path(self):
  bad=b'\0'*8+struct.pack('<I',1)+b'map/puzzle/fake.pul\0'
  with self.assertRaises(ValueError):dmap_parts(authored(tail=bad))
  (self.r/'map/map/example.dmap').write_bytes(authored(tail=bad));self.assertEqual(evaluate(self.r,928)['status'],'cannot_compare')
 def test_declared_pux_if_physically_present_precedes_candidate(self):
  p=self.r/'puzzlesave';p.mkdir();(p/'unknown.pux').write_bytes(b'unknown format')
  x=evaluate(self.r,928);self.assertEqual(x['status'],'cannot_compare');self.assertEqual(x['candidate'],'puzzlesave/unknown.pux')
if __name__=='__main__':unittest.main()
