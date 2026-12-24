"""Private built-from-scratch DDS and C3 test fixtures; not actual visual art."""
import csv,json,os,subprocess,sys,tempfile,unittest
from pathlib import Path
from PIL import Image
PROJECT=Path(__file__).resolve().parents[2]
sys.path[:0]=[str(PROJECT/'tools'),str(PROJECT/'tests')]
from native_name_effect_audit import audit,prepare,selection_file,enrich_selection,name_hash,SEL_SCHEMA
from audit_school_visual import G,S,A,route
from fx_group_cache import canonical
from refresh_fx_admitted import checked_snapshot
from scene_prepare_test import c3_particle

class NameEffects(unittest.TestCase):
    def setUp(self):
        self.t=tempfile.TemporaryDirectory(prefix='kx-name-effect-')
        self.root=Path(self.t.name)/'source';self.cache=Path(self.t.name)/'cache';self.root.mkdir()
        self.table=self.root/'ini_明文/sdb_tsv/MagicType.tsv';self.table.parent.mkdir(parents=True)
        self.rows=[]
        for id,nm in (('123456','name_a'),('123457','name_b'),('123458','NULL'),('123459','name_c'),('123460','name_passive')):
            row={k:'NULL' for k in G|S};row.update({k:'0' for k in A})
            row.update(idType=id,uLevel='1',strNameEffect=nm,strAtkEffect='unrelated_skill_main_group',bHasAtk='1',uAtkAction='401')
            self.rows.append(row)
        self.write_rows(self.rows)
        lower=self.root/'ini/sdb_tsv';lower.mkdir(parents=True);(lower/'MagicType.tsv').write_text('encrypted unrelated source')
        self.sel={'schema':SEL_SCHEMA,'rows':{r['idType']+':1':{'scope':'ordinary_school','passive':r['idType']=='123460','source_route_sha256':canonical(route(r))} for r in self.rows}}
        self.sel,_=enrich_selection(self.root,self.sel)
        rootfx=self.root/'c3/effect'
        self.dds=rootfx/'name/name_a';self.mesh=rootfx/'name/name_b';self.main=rootfx/'skill/unrelated_skill_main_group'
        for d in (self.dds,self.mesh,self.main):d.mkdir(parents=True)
        Image.new('RGBA',(8,6),(205,70,40,255)).save(self.dds/'a.dds')
        c3_particle(self.mesh/'one.c3','one.dds');Image.new('RGBA',(8,8),(30,210,130,255)).save(self.mesh/'one.dds')
        c3_particle(self.main/'one.c3','one.dds');Image.new('RGBA',(8,8),(20,120,230,255)).save(self.main/'one.dds')
    def tearDown(self):self.t.cleanup()
    def write_rows(self,rows):
        with self.table.open('w',encoding='utf-8',newline='') as f:
            w=csv.DictWriter(f,['idType','uLevel','strNameEffect',*G,*S,*A],delimiter='\t');w.writeheader();w.writerows(rows)
    def test_original_independent_hash_and_actual_scope(self):
        r,_,_=audit(self.root,self.sel)
        self.assertEqual(r['source']['actual_path'],'ini_明文/sdb_tsv/MagicType.tsv')
        self.assertEqual(r['summary']['rank_results'],{'exact_name_effect_reference':3,'original_name_field_null':1,'passive_excluded':1})
        self.assertEqual(r['groups']['name_a']['status'],'native_dds_texture_only')
        self.assertEqual(r['groups']['name_b']['status'],'native_c3_candidate')
        self.assertEqual(r['groups']['name_c']['status'],'source_group_missing')
        self.assertEqual(set(r['groups']),{'name_a','name_b','name_c'})
        q=[dict(v) for v in self.rows];q[0]['strNameEffect']='changed_name';self.write_rows(q)
        after,_,_=audit(self.root,self.sel)
        self.assertEqual(after['rows']['123456:1']['status'],'changed_invalid_or_missing_name_field')
        self.assertNotIn('changed_name',after['groups'])
        self.assertEqual(canonical(route(q[0])),self.sel['rows']['123456:1']['source_route_sha256'])
        q[0]['strNameEffect']='../outside';self.write_rows(q)
        raw=self.sel['rows']['123456:1'];previous=raw['source_name_effect_sha256'];raw['source_name_effect_sha256']=name_hash('../outside')
        unsafe,_,_=audit(self.root,self.sel);self.assertEqual(unsafe['rows']['123456:1']['status'],'unsafe_original_name_group_ref');self.assertNotIn('../outside',unsafe['groups'])
        raw['source_name_effect_sha256']=previous
        self.write_rows(self.rows+[self.rows[1]])
        after,_,_=audit(self.root,self.sel)
        self.assertIn('123457:1',after['source']['duplicate_selected_keys'])
        self.assertNotIn('name_b',after['groups'])
    def test_unproved_and_wrong_route_rejected(self):
        self.sel['rows']['123456:1'].pop('source_name_effect_sha256')
        q=[dict(v) for v in self.rows];q[1]['uAtkAction']='402';self.write_rows(q)
        r,_,_=audit(self.root,self.sel)
        self.assertEqual(r['rows']['123456:1']['status'],'independent_name_proof_not_available')
        self.assertEqual(r['rows']['123457:1']['status'],'changed_or_missing_original_route')
        self.assertNotIn('name_a',r['groups']);self.assertNotIn('name_b',r['groups'])
        with self.assertRaises(ValueError):enrich_selection(self.root,self.sel)
    def test_exact_preview_no_main_art_and_reuse(self):
        counts=prepare(self.root,self.cache,None,self.sel,True)
        self.assertEqual(counts['texture_previews'],1);self.assertEqual(counts['c3_preview_groups'],1)
        p=self.cache/'name-effects.json';r=json.loads(p.read_text())
        self.assertEqual(r['runtime_playback'],'not_enabled');self.assertFalse((self.cache/'effects.json').exists())
        self.assertNotIn('unrelated_skill_main_group',r['groups'])
        proc=subprocess.run([sys.executable,'-B',str(PROJECT/'tools/fx_prepare.py'),'--root',str(self.root),'--cache',str(self.cache),'--skills','123456','--portable'],capture_output=True,text=True,timeout=30)
        self.assertEqual(proc.returncode,2,proc.stderr);self.assertFalse((self.cache/'effects.json').exists())
        tex=r['groups']['name_a']['texture_previews'][0]
        self.assertEqual((tex['width'],tex['height']),(8,6))
        self.assertEqual(tex['status'],'actual_texture_preview_only')
        self.assertTrue((self.cache/tex['src']).is_file())
        self.assertTrue((self.cache/r['groups']['name_b']['animation_preview']['src']).is_file())
        prepare(self.root,self.cache,None,self.sel,True);warm=json.loads(p.read_text())
        self.assertTrue(warm['groups']['name_a']['texture_previews'][0]['reused'])
        self.assertEqual(warm['incremental']['groups_reused'],1)
        dds=self.dds/'a.dds';old=dds.stat()
        Image.new('RGBA',(8,6),(45,105,225,255)).save(dds);os.utime(dds,ns=(old.st_atime_ns,old.st_mtime_ns))
        prepare(self.root,self.cache,None,self.sel,True);updated=json.loads(p.read_text())
        self.assertNotEqual(updated['groups']['name_a']['texture_previews'][0]['src'],tex['src'])
        self.assertFalse(updated['groups']['name_a']['texture_previews'][0]['reused'])
        dds.unlink();prepare(self.root,self.cache,None,self.sel,True);missing=json.loads(p.read_text())
        self.assertEqual(missing['groups']['name_a']['status'],'source_group_missing')
        self.assertNotIn('texture_previews',missing['groups']['name_a'])
    def test_duplicate_and_isolation(self):
        d=self.root/'c3/effect/other/name_a';d.mkdir(parents=True);Image.new('RGBA',(4,4),(0,180,90,255)).save(d/'extra.dds')
        r,_,_=audit(self.root,self.sel);self.assertEqual(r['groups']['name_a']['status'],'source_group_ambiguous')
        self.cache.mkdir();runtime=self.cache/'effects.json';runtime.write_text('existing runtime')
        with self.assertRaises(ValueError):prepare(self.root,self.cache,None,self.sel,True)
        self.assertEqual(runtime.read_text(),'existing runtime')
    def test_live_refresh_can_freeze_new_name_proof(self):
        rows=[{'id':r['idType'],'school':1,'ranks':[1],'passive':False,'route_proofs':[{'rank':1,'route':route(r)}]} for r in self.rows[:2]]
        receipt='ADMITTED_SCHOOL_VISUAL '+json.dumps({'roots':2,'rows':rows})
        live=checked_snapshot(self.root,receipt,'0'*40)
        self.assertEqual(live['rows']['123456:1']['source_name_effect_sha256'],name_hash('name_a'))
        self.assertEqual(live['rows']['123457:1']['source_name_effect_sha256'],name_hash('name_b'))
if __name__=='__main__':unittest.main()
