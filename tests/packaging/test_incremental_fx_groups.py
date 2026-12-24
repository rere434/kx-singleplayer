"""Tiny authored fixtures test cache lifecycle; not original gameplay art."""
import csv, json, os, subprocess, sys, tempfile, unittest
from pathlib import Path
from PIL import Image
PROJECT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(PROJECT/'tools'))
sys.path.insert(0,str(PROJECT/'tests'))
from scene_prepare_test import c3_particle
from audit_school_visual import G,S,A
from fx_group_cache import guard
def actual_fixture(root):
    path=root/"ini/sdb_tsv/MagicType.tsv";path.parent.mkdir(parents=True)
    cols=['idType','uLevel',*G,*S,*A]
    with path.open('w',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,cols,delimiter='\t');w.writeheader()
        for skill,group in (("123456","fixture_a"),("123457","fixture_a"),("123458","fixture_b")):
            row={k:"NULL" for k in G|S};row.update({k:"0" for k in A})
            row.update(idType=skill,uLevel="1",bHasAtk="1",uAtkAction="401",uAtkDelay="100",strAtkEffect=group)
            w.writerow(row)
    for n in ('fixture_a','fixture_b'):
        d=root/"c3/effect/magic"/n;d.mkdir(parents=True)
        c3_particle(d/"1.c3","1.dds")
        Image.new('RGBA',(8,8),(20,230,80,240)).save(d/"1.dds")
    return path
class Incremental(unittest.TestCase):
    def setUp(self):
        self.t=tempfile.TemporaryDirectory(prefix='kx-fx-incremental-')
        self.root=Path(self.t.name)/'source';self.cache=Path(self.t.name)/'cache'
        self.root.mkdir();self.table=actual_fixture(self.root)
    def tearDown(self):self.t.cleanup()
    def call(self,*extra,expected=0):
        r=subprocess.run([sys.executable,'-B',str(PROJECT/'tools/fx_prepare.py'),'--root',str(self.root),'--cache',str(self.cache),'--skills','123456','123457','123458','--portable',*extra],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=90)
        self.assertEqual(r.returncode,expected,r.stdout);return r.stdout
    def report(self):return json.loads((self.cache/'effects.json').read_text())
    def stats(self):return self.report()['incremental']
    def test_checkpoint_shared_group_and_warm(self):
        self.call('--limit-new-groups','1',expected=3)
        self.assertFalse((self.cache/'effects.json').exists())
        self.assertEqual(len(list((self.cache/'group_records').glob('*.json'))),1)
        self.assertFalse((self.cache/'.prepare.lock').exists())
        self.call();self.assertEqual(self.stats()['groups_reused'],1);self.assertEqual(self.stats()['groups_baked'],1)
        self.assertEqual(self.report()['coverage']['ready'],2)
        self.call();self.assertEqual(self.stats()['groups_baked'],0);self.assertEqual(self.stats()['groups_reused'],2)
    def test_same_metadata_source_change_corruption_removal(self):
        self.call();before=self.report()
        p=self.root/'c3/effect/magic/fixture_a/1.dds';st=p.stat()
        Image.new('RGBA',(8,8),(230,20,60,240)).save(p);os.utime(p,ns=(st.st_atime_ns,st.st_mtime_ns))
        self.assertEqual(p.stat().st_size,st.st_size);self.assertEqual(p.stat().st_mtime_ns,st.st_mtime_ns)
        self.call();after=self.report()
        self.assertEqual(self.stats()['groups_baked'],1);self.assertEqual(self.stats()['groups_reused'],1)
        self.assertNotEqual(after['groups']['fixture_a']['src'],before['groups']['fixture_a']['src'])
        self.assertEqual(after['groups']['fixture_b']['src'],before['groups']['fixture_b']['src'])
        atlas=self.cache/after['groups']['fixture_a']['src'];blob=bytearray(atlas.read_bytes());blob[-1]^=1;atlas.write_bytes(blob)
        self.call();self.assertEqual(self.stats()['groups_baked'],1);self.assertEqual(self.stats()['invalid_group_records'],1)
        p.unlink();self.call();g=self.report()['groups']['fixture_a'];self.assertEqual(g['status'],'no_renderable_material');self.assertNotIn('src',g)
        p.with_suffix('.c3').unlink();self.call();g=self.report()['groups']['fixture_a'];self.assertEqual(g['status'],'source_group_missing');self.assertNotIn('src',g)
    def test_strict_and_explicit_inferred(self):
        c3_particle(self.root/'c3/effect/magic/fixture_a/1.c3','unmatched.dds')
        self.call();g=self.report()['groups']['fixture_a'];self.assertEqual(g['status'],'no_renderable_material');self.assertEqual(len(g['extra']['inferredMaterialLayersSkipped']),1)
        self.call('--allow-inferred-materials');g=self.report()['groups']['fixture_a'];self.assertIn('src',g);self.assertEqual(g['status'],'partial')
        self.assertTrue(g['extra']['inferMaterialLayers'])
    def test_existing_manifest_not_replaced_by_checkpoint(self):
        self.call();before=(self.cache/'effects.json').read_bytes()
        for k in ('fixture_a','fixture_b'):
            Image.new('RGBA',(8,8),(100,70,230,255)).save(self.root/'c3/effect/magic'/k/'1.dds')
        self.call('--limit-new-groups','1',expected=3);self.assertEqual((self.cache/'effects.json').read_bytes(),before)
        self.call();self.assertEqual(self.stats()['groups_reused'],1);self.assertEqual(self.stats()['groups_baked'],1)
    def test_lock_active_and_dead_owner(self):
        self.cache.mkdir()
        with guard(self.cache):
            with self.assertRaises(ValueError):
                with guard(self.cache):pass
        child=subprocess.Popen([sys.executable,'-c','pass']);child.wait()
        (self.cache/'.prepare.lock').write_text(str(child.pid))
        with guard(self.cache):self.assertEqual((self.cache/'.prepare.lock').read_text(),str(os.getpid()))
        self.assertFalse((self.cache/'.prepare.lock').exists())
if __name__=='__main__':unittest.main()
