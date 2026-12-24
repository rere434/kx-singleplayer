"""Authored local scene, ANI, mask and DDS controls; no original game files."""
import os, struct, sys, tempfile, unittest
from pathlib import Path
P=Path(__file__).resolve().parents[1];sys.path.insert(0,str(P/'tools'))
from scene_parts import audit, parse
from scene_mask_evidence import match
import numpy as np
from PIL import Image
def part(section='bud.tga',w=2,h=3,offset=(-7,-13)):
    # Valid fixed fields; unused bytes can be old memory and are NEVER scanned for guessed paths.
    ani=b'ani/scene.ani\0map/scene/unrelated.scene'
    fields=struct.pack('<256s64s9i',ani,section.encode()+b'\0noother',*offset,200,w,h,30,0,0,535353)
    return fields+struct.pack('<3i',1,0,30)*w*h
def img_at(p,a):
    rgba=np.zeros(a.shape+(4,),dtype=np.uint8);rgba[:,:,:3]=(24,106,210);rgba[:,:,3]=a.astype(np.uint8)*255
    Image.fromarray(rgba,'RGBA').save(p)
def shape():
    y,x=np.indices((96,96));q=((x-35)**2+(y-42)**2<30**2)|((x>40)&(x<72)&(y>40)&(y<78))
    q&=~((x%11==3)&(y%3==2));q&=~((x>35)&(x<55)&(y>25)&(y<35));return q
class Test(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory(prefix='kx-scenes-test-');self.base=Path(self.temp.name);self.root=self.base/'source';self.out=self.base/'out';self.out.mkdir()
        for d in ['map/scene','ani','data/map/scene/flower']:(self.root/d).mkdir(parents=True)
        self.scene=self.root/'map/scene/test.scene';self.scene.write_bytes(struct.pack('<I',2)+part()+part('other.tga',1,3,(2,6)))
        self.ani=self.root/'ani/scene.ani';self.ini='[bud.tga]\nFrameAmount=1\nFrame0=data/map/scene/flower/bud.msk\n';self.ani.write_text(self.ini)
        self.m=self.root/'data/map/scene/flower/bud.msk';self.d=self.m.with_suffix('.dds');self.q=shape()
        self.m.write_bytes(np.packbits(self.q,axis=1,bitorder='little').tobytes());img_at(self.d,self.q)
    def tearDown(self):self.temp.cleanup()
    def states(self):return audit(self.root,True,'test.scene',True,self.out)
    def test_ordered_parts_exact_binding_and_eof(self):
        r=self.states();self.assertEqual(r['counts']['footprint_cells'],9)
        parts=r['definitions'][0]['parts'];self.assertEqual([p['raw_offset'] for p in parts],[[-7,-13],[2,6]]);self.assertEqual(parts[1]['state'],'unlisted_section')
        self.assertEqual(parts[0]['frames'],['data/map/scene/flower/bud.msk'])
        ev=parts[0]['local_mask_evidence'][0];self.assertEqual(ev['state'],'verified_local_silhouette_candidate');self.assertEqual(ev['worst_class_agreement'],1)
        with Image.open(self.out/ev['preview_png']) as actual:self.assertTrue(np.array_equal(np.asarray(actual.getchannel('A'))>0,self.q))
        self.assertEqual(self.states()['definitions'][0]['parts'][0]['local_mask_evidence'][0]['preview_not_written'],'filename_already_exists')
        self.assertEqual(parse(self.scene.read_bytes(),True)[1]["cell_triplets"],[[1,0,30]]*3)
        for b in [self.scene.read_bytes()[:-2],self.scene.read_bytes()+b'junk',struct.pack('<I',2)+part()]:
            with self.assertRaises(ValueError):parse(b)
    def test_nonmatching_and_ambiguous_not_material(self):
        img_at(self.d,np.roll(self.q,9,axis=0));r=self.states();self.assertEqual(r['local_mask_evidence'],{'silhouette_mismatch':1});self.assertFalse(list(self.out.iterdir()))
        img_at(self.d,np.ones_like(self.q));self.assertEqual(match(self.m,self.d)[0]['state'],'dds_alpha_not_discriminating')
        sym=self.q|self.q[:,::-1];self.m.write_bytes(np.packbits(sym,axis=1).tobytes());img_at(self.d,sym)
        self.assertEqual(match(self.m,self.d)[0]['state'],'orientation_ambiguous')
    def test_missing_original_and_untrusted_reference(self):
        self.m.unlink();r=self.states();self.assertEqual(r['local_mask_evidence'],{'missing_source_or_candidate':1});self.assertEqual(r['counts']['any_local_same_stem_dds'],1)
        self.ani.write_text(self.ini+self.ini);self.assertEqual(self.states()['binding_states']['invalid_section'],1)
        self.ani.write_text(self.ini.replace('data/map/scene/flower/bud.msk','../private.msk'));self.assertEqual(self.states()['binding_states']['invalid_section'],1)
        with self.assertRaises(ValueError):audit(self.root,True,'../test.scene')
        with self.assertRaises(ValueError):audit(self.root,True,'test.scene',True,self.root)
    def test_bad_filename_alias_rejected(self):
        if os.name=='nt':self.skipTest('fixture requires case-sensitive filesystem')
        (self.root/'ani/SCENE.ANI').write_text(self.ini);self.assertEqual(self.states()['binding_states'],{'unlisted_section':2})
        (self.root/'ani/SCENE.ANI').unlink();self.d.unlink();self.d.symlink_to(self.out/'missing');self.assertEqual(self.states()['local_mask_evidence'],{'missing_source_or_candidate':1})
if __name__=='__main__':unittest.main()
