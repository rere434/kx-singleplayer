"""Synthetic, tiny original-format controls. No original game assets checked in."""
import contextlib, gzip, hashlib, io, json, os, struct, sys, tempfile, unittest, shutil, subprocess
from pathlib import Path
from PIL import Image
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
import scene_prepare as s

def c3_particle(path,name="1.dds"):
    def string(v):
        b=v.encode("ascii")+b"\0";return struct.pack("<I",len(b))+b
    blob=string("fixture-particle")+string(name)+struct.pack("<3I",0,0,3)
    m=[float(i%5==0) for i in range(16)]
    for x in (-12.,0.,12.):
        blob+=struct.pack("<I5f16f",1,x,0.,-2.,.25,8.,*m)
    path.write_bytes(b"MAXFILE C3 00001PTCL"+struct.pack("<I",len(blob))+blob)

def c3_mesh(path, unknown_draw=False):
    def st(name):
        b=name.encode()+b"\0";return struct.pack("<I",len(b))+b
    b=st("fixture-quad")+struct.pack("<3I",0,4,0)
    vertices=[(-5,0,-5,0,1),(5,0,-5,1,1),(5,0,5,1,0),(-5,0,5,0,0)]
    for v in vertices:b+=struct.pack("<10f",*v,0,0,0,0,0)
    b+=struct.pack("<II6H",2,0,0,1,2,0,2,3)+st("1.dds")
    m=[float(i%5==0) for i in range(16)]
    b+=struct.pack("<6f16fI",0,0,0,0,0,0,*m,1)
    b+=struct.pack("<I",0) # alpha
    b+=struct.pack("<I",int(unknown_draw)) # unknown discrete display track
    if unknown_draw:b+=struct.pack("<IfII",0,1.,0,0)
    b+=struct.pack("<I",0)
    b+=b"STEP"+struct.pack("<2f",.21,0.)+b"2SID"
    m=struct.pack("<II4sII16f",1,3,b"KKEY",1,0,*m)
    path.write_bytes(b"MAXFILE C3 00001PHY4"+struct.pack("<I",len(b))+b+b"MOTI"+struct.pack("<I",len(m))+m)

def tiny_dmap(root,keys,unknown=False):
    data=bytearray(286)
    struct.pack_into("<I",data,0,1005);struct.pack_into("<II",data,268,1,1)
    data.extend(struct.pack("<II",0,len(keys)+(1 if unknown else 0)))
    for key in keys:
        data.extend(struct.pack("<I64sii6f",19,key.encode(),32,16,0.,0.,0.,1.,1.,1.))
    if unknown:data.extend(struct.pack("<I",91))
    data.extend(struct.pack("<I",0))
    p=root/"map/map/bamboo.dmap";p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data);return p

def build_group(root,key,name="1.dds",where="mine",dds=True):
    target=root/"c3/effect/scene"/where/key;target.mkdir(parents=True,exist_ok=True)
    c3_particle(target/"1.c3",name)
    if dds:
        im=Image.new("RGBA",(4,4),(20,200,90,240));im.putpixel((0,1),(40,90,180,130));im.save(target/"1.dds")
    return target

def dig(root):
    return {x.relative_to(root).as_posix():hashlib.sha256(x.read_bytes()).hexdigest() for x in root.rglob("*") if x.is_file()}

class Scene(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(prefix="kx-scene-test-")
        b=Path(self.tmp.name);self.root=b/"source";self.root.mkdir();self.cache=b/"cache"
    def tearDown(self):self.tmp.cleanup()
    def run_bake(self):
        with contextlib.redirect_stdout(io.StringIO()),contextlib.redirect_stderr(io.StringIO()):
            code=s.main(["--root",str(self.root),"--cache",str(self.cache),"--maps","bamboo","--portable"])
        return code
    def result(self):return json.loads((self.cache/"scene_effects.json").read_text())
    def test_exact_motion_material_and_missing(self):
        tiny_dmap(self.root,["fixture_exact","fixture_exact","fixture_missing","fixture_wrong"])
        p=build_group(self.root,"fixture_exact");build_group(self.root,"fixture_wrong",name="other.dds")
        before=dig(self.root);self.assertEqual(self.run_bake(),0);self.assertEqual(dig(self.root),before)
        r=self.result();self.assertEqual(r["coverage"]["placements"],4);self.assertEqual(r["coverage"]["ready"],1)
        self.assertEqual(r["maps"]["bamboo"]["sha256"],before["map/map/bamboo.dmap"])
        g=r["groups"]["fixture_exact"];self.assertEqual(g["frames"],3);self.assertEqual(g["source_frames"],3);self.assertEqual(g["visible_frames"],3)
        self.assertEqual(g["binding"],s.BINDING);self.assertEqual(g["source_dir"],p.relative_to(self.root).as_posix())
        self.assertEqual(set(v["path"] for v in g["sources"]),{(p/"1.c3").relative_to(self.root).as_posix(),(p/"1.dds").relative_to(self.root).as_posix()})
        self.assertTrue(all(before[v["path"]]==v["sha256"] for v in g["sources"]))
        self.assertTrue(all(0<=v<=1 for v in g["anchor"]));self.assertTrue(g["map_width"]>0 and g["map_height"]>0)
        path=self.cache/g["src"];self.assertEqual(g["sha256"],hashlib.sha256(path.read_bytes()).hexdigest())
        with Image.open(path) as im:
            x=[]
            for i in range(3):
                left,top=i%g["cols"]*g["cellW"],i//g["cols"]*g["cellH"]
                arr=np.asarray(im.crop((left,top,left+g["cellW"],top+g["cellH"])))
                pts=np.where(arr[:,:,3]>0)
                self.assertGreater(len(pts[0]),0);x.append(float(pts[1].mean()))
            self.assertLess(x[0],x[1]);self.assertLess(x[1],x[2])
        self.assertEqual(r["groups"]["fixture_missing"]["status"],"source_group_missing")
        w=r["groups"]["fixture_wrong"];self.assertEqual(w["status"],"missing_or_unproven_material");self.assertNotIn("src",w)
        (p/"1.dds").unlink();self.assertEqual(self.run_bake(),0);self.assertNotIn("src",self.result()["groups"]["fixture_exact"])
    def test_ambiguous_duplicate_and_unknown_record(self):
        tiny_dmap(self.root,["fixture_duplicate"])
        build_group(self.root,"fixture_duplicate");build_group(self.root,"fixture_duplicate",where="other")
        self.assertEqual(self.run_bake(),0);self.assertEqual(self.result()["groups"]["fixture_duplicate"]["status"],"ambiguous_scene_group")
        tiny_dmap(self.root,["fixture_duplicate"],unknown=True)
        self.assertEqual(self.run_bake(),0);self.assertEqual(self.result()["groups"],{});self.assertEqual(self.result()["maps"]["bamboo"]["state"],"unsupported_object_layout")
    def test_authored_mesh_uv_step_and_unknown_visibility(self):
        tiny_dmap(self.root,["fixture_exact"]);p=build_group(self.root,"fixture_exact")
        c3_mesh(p/"1.c3")
        im=Image.new("RGBA",(8,4),(255,0,0,255))
        for x in range(4,8):
            for y in range(4):im.putpixel((x,y),(0,0,255,255))
        im.save(p/"1.dds")
        self.assertEqual(self.run_bake(),0);g=self.result()["groups"]["fixture_exact"]
        self.assertEqual(g["status"],"ready");self.assertEqual(g["frames"],3)
        px=[]
        with Image.open(self.cache/g["src"]) as atlas:
            for i in range(3):
                left,top=i%g["cols"]*g["cellW"],i//g["cols"]*g["cellH"]
                px.append(atlas.crop((left,top,left+g["cellW"],top+g["cellH"])).tobytes())
        self.assertNotEqual(px[0],px[1])
        c3_mesh(p/"1.c3",unknown_draw=True)
        self.assertEqual(self.run_bake(),0);g=self.result()["groups"]["fixture_exact"]
        self.assertEqual(g["status"],"unsupported_mesh_tracks");self.assertNotIn("src",g)
    def test_manifest_gap_not_ready(self):
        tiny_dmap(self.root,["fixture_exact"]);p=build_group(self.root,"fixture_exact")
        m=self.root/"_manifest";m.mkdir()
        with gzip.open(m/"manifest_full.tsv.gz","wt",encoding="utf-8") as f:
            f.write("path\tsize_bytes\n")
            for n in ("1.c3","1.dds","2.c3"):
                q=p/n;f.write(q.relative_to(self.root).as_posix()+"\t"+str(q.stat().st_size if q.exists() else 123)+"\n")
        self.assertEqual(self.run_bake(),0);g=self.result()["groups"]["fixture_exact"]
        self.assertEqual(g["status"],"manifest_mismatch");self.assertNotIn("src",g)
    @unittest.skipUnless(os.name=="posix" and shutil.which("c++"),"local optional compiler")
    def test_optional_native_matches_portable(self):
        with tempfile.TemporaryDirectory(prefix="kx-scene-compare-") as tmp:
            lib=Path(tmp)/"scene.so"
            subprocess.run(["c++","-std=c++17","-O3","-shared","-fPIC",str(Path(s.__file__).with_name("fx_baker")/"scene_raster.cpp"),"-o",str(lib)],check=True,timeout=60)
            s.use_raster(lib)
            xy=np.array([[1.,1.],[6.1,1.],[6.,5.],[1.,5.]])
            uv=np.array([[.02,0.],[.97,.01],[.97,.98],[0.,.95]])
            tri=np.array([[0,1,2],[0,2,3]])
            tex=np.array([[[20,200,90,240],[30,50,110,190]],[[40,120,60,100],[90,40,130,200]]],dtype='u1')
            a=np.zeros((8,8,4),'f4');b=a.copy()
            try:
                s.blend(a,xy,uv,tri,tex,.77);s.blend_portable(b,xy,uv,tri,tex,.77)
                self.assertLess(np.max(np.abs(a-b)),1e-6)
            finally:s._raster=None
    def test_root_and_output_safety(self):
        with contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(s.main(["--root",str(self.root),"--cache",str(self.root/"out")]),2)
        self.assertFalse((self.root/"out").exists())
        if os.name=="posix":
            tiny_dmap(self.root,["fixture_exact"]);p=build_group(self.root,"fixture_exact");(p/"fake.dds").symlink_to(p/"1.dds")
            self.assertEqual(self.run_bake(),2);self.assertFalse((self.cache/"scene_effects.json").exists())

if __name__=="__main__":unittest.main()
