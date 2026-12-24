"""Motion-format unit fixtures and optional actual-source reference tests.

No original material/source is bundled. With --root and --godot, compare
actual supplied 5670 original XKEY/ZKEY/KKEY matrices to the existing
Godot reader and actual FX dense/multibone parsing under exact material
policy. Synthetic fixtures only establish malformed-data handling.
"""
import argparse, json, os, struct, subprocess, sys, tempfile, unittest
from pathlib import Path
import numpy as np
HERE=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(HERE))
from tools.fx_baker import c3

def chunks(path):
    data=path.read_bytes()
    if data[:16]!=b"MAXFILE C3 00001":raise ValueError("bad C3 header")
    p=16
    while p<len(data):
        tag,n=struct.unpack_from("<4sI",data,p);p+=8
        if n>len(data)-p:raise ValueError("bad C3 chunk")
        yield tag,data[p:p+n];p+=n

class FormatFixtures(unittest.TestCase):
    def packed(self,tag,frames,rows,nb=1):
        b=struct.pack("<II4sI",nb,frames,tag,len(rows))
        for f,values in rows:
            b+=struct.pack("<I" if tag==b"KKEY" else "<H",f)
            b+=np.asarray(values,dtype="<f4").tobytes()
        return b+b"\0"*4
    def test_xkey_row_translation(self):
        a=np.eye(4,dtype="f4");b=a.copy();b[3,:3]=[2,4,6]
        raw=self.packed(b"XKEY",3,[(0,a[:,:3]),(2,b[:,:3])])
        frames,count,kind=c3.motion_frames(raw)
        self.assertEqual((count,kind),(2,"XKEY"))
        np.testing.assert_array_equal(frames[1,0,3,:],[1,2,3,1])
    def test_zkey_source_row_basis(self):
        s=np.sqrt(.5)
        raw=self.packed(b"ZKEY",1,[(0,[0.,0.,s,s,3.,2.,1.])])
        frames,_,_=c3.motion_frames(raw)
        np.testing.assert_allclose(frames[0,0],[[0,1,0,0],[-1,0,0,0],[0,0,1,0],[3,2,1,1]],atol=1e-6)
    def test_dense_affine_exact(self):
        a=np.eye(4,dtype="<f4");b=a.copy();b[3,2]=5.
        raw=struct.pack("<II",1,2)+a.tobytes()+b.tobytes()+b"\0"*4
        frames,count,kind=c3.motion_frames(raw)
        self.assertEqual((count,kind),(2,"dense-affine"))
        np.testing.assert_array_equal(frames[:,0],[a,b])
        corrupt=b.copy();corrupt[0,3]=.2
        with self.assertRaises(ValueError):c3.motion_frames(struct.pack("<II",1,2)+a.tobytes()+corrupt.tobytes()+b"\0"*4)
        with self.assertRaises(ValueError):c3.motion_frames(raw[:-1]+b"\1")
        with self.assertRaises(ValueError):c3.motion_frames(struct.pack("<II",2,1)+a.tobytes()+b.tobytes()+b"\0"*4)
    def test_invalid_tagged_rejected(self):
        raw=self.packed(b"XKEY",2,[(0,np.eye(4)[:,:3])])
        with self.assertRaises(ValueError):c3.motion_keys(raw[:-5])
        with self.assertRaises(ValueError):c3.motion_keys(raw[:-1]+b"\1")
        with self.assertRaises(ValueError):c3.motion_keys(self.packed(b"XKEY",2,[(2,np.eye(4)[:,:3])]))
        with self.assertRaises(ValueError):c3.motion_keys(self.packed(b"XKEY",2,[(1,np.eye(4)[:,:3]),(0,np.eye(4)[:,:3])]))
        with self.assertRaises(ValueError):c3.motion_keys(self.packed(b"XKEY",2,[(0,np.eye(4)[:,:3]),(0,np.eye(4)[:,:3])]))

def actual(root,godot):
    examples=["npc/012/120.c3","destroyedrole/002/100.c3","head/001117000.c3","effect/npc/795/101.c3"]
    paths=[root/"c3"/x for x in examples]
    assert all(p.is_file() for p in paths),"actual owner-provided sample missing"
    with tempfile.TemporaryDirectory(prefix="kx-native-motion-proof-") as td:
        env=dict(os.environ,HOME=td,XDG_DATA_HOME=td+"/data",XDG_CONFIG_HOME=td+"/config",XDG_CACHE_HOME=td+"/cache")
        cmd=[str(godot),"--headless","--path",str(HERE),"--log-file",td+"/godot.log","--script","res://tests/fx/native_motion_reader_reference.gd","--",*map(str,paths)]
        r=subprocess.run(cmd,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,encoding="utf-8",check=True,timeout=120)
        rows=[json.loads(x.partition(" ")[2]) for x in r.stdout.splitlines() if x.startswith("NATIVE_MOTION_REFERENCE ")]
        assert len(rows)==1 and len(rows[0])==len(paths)
        checks=0;delta=0.
        for row in rows[0]:
            path=Path(row["path"]);ch=list(chunks(path))
            m=[s for t,s in ch if t==b"MOTI"][row["motion_index"]]
            keys,_,nf,kind=c3.motion_keys(m);mat,nk,tag=c3.motion_frames(m)
            assert row["kind"]==kind==tag and row["keys"]==keys.tolist() and row["frames"]==nf and row["bones"]==mat.shape[1] and nk==len(keys)
            checks+=1
            for f,bones in row["sample"].items():
                for bone,value in bones.items():
                    b=mat[int(f),int(bone),:,:3]
                    delta=max(delta,float(np.max(np.abs(np.asarray(value)-b))))
                    np.testing.assert_allclose(value,b,atol=2e-4,rtol=3e-6);checks+=1
            if row["skinned"]:
                mesh=[s for t,s in ch if t==b"PHY4"][0]
                q=4+c3.u(mesh,0);n=c3.u(mesh,q+4)+c3.u(mesh,q+8);q+=12
                vertex_raw=mesh[q:q+40*n];v=np.frombuffer(vertex_raw,dtype="<f4").reshape(n,10)
                sk=c3.skin_motion(v,vertex_raw,mat)
                for f,vertices in row["skinned"].items():
                    for index,value in vertices.items():
                        # Godot body reader converts source X,Y,Z into display X,-Z,Y.
                        point=sk[int(f),int(index)]
                        np.testing.assert_allclose(value,[point[0],-point[2],point[1]],atol=4e-3,rtol=3e-5);checks+=1
            print("actual primitive",Path(row["path"]).relative_to(root),kind,"frames",nf,"bones",mat.shape[1])
        c3.ROOT=root/"c3"/"effect";c3.OUT=Path(td)
        source=c3.run("action_beckon",c3.ROOT/"other"/"action_beckon")
        assert source["frames"]==111 and len(source["layers"])==31 and not source["errors"] and not source["unboundChunks"]
        assert sum(l.get("motion")=="dense-affine" for l in source["layers"])==29 and all(l.get("binding")=="embedded basename + same effect directory" for l in source["layers"]);checks+=2
        data=np.load(c3.OUT/"action_beckon.npz")
        assert any(np.any(np.abs(data[l["key"]+"_pos"][0]-data[l["key"]+"_pos"][-1])>1e-4) for l in source["layers"] if l["type"]=="mesh");checks+=1
        data.close()
        # Test separation of unknown adjunct bytes on a temporary controlled
        # copy, NOT a naturally occurring CCFL/MNEW source or playback proof.
        original=c3.ROOT/"other"/"action_beckon"
        fixture=Path(td)/"adjunct_fixture";fixture.mkdir()
        import shutil
        shutil.copyfile(original/"1.dds",fixture/"1.dds")
        body=b"MAXFILE C3 00001";seen=False
        for tag,chunk in chunks(original/"1.c3"):
            if tag==b"MOTI" and not seen:
                body+=struct.pack("<4sI",b"CCFL",4)+b"demo"
            body+=struct.pack("<4sI",tag,len(chunk))+chunk
            if tag==b"MOTI" and not seen:
                body+=struct.pack("<4sI",b"MNEW",4)+b"demo";seen=True
        assert seen
        (fixture/"1.c3").write_bytes(body);c3.ROOT=Path(td)
        adjunct=c3.run("adjunct_fixture",fixture)
        assert not adjunct["errors"] and adjunct["layers"] and [v["tag"] for v in adjunct["unboundChunks"]]==["CCFL","MNEW"];checks+=1
        print("actual reference checks",checks,"max matrix delta",delta)
        return checks
if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument("--root",type=Path);ap.add_argument("--godot",type=Path)
    a=ap.parse_args();res=unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromTestCase(FormatFixtures))
    if not res.wasSuccessful():raise SystemExit(1)
    if bool(a.root)!=bool(a.godot):ap.error("--root and --godot must be supplied together")
    if a.root:actual(a.root.resolve(strict=True),a.godot.resolve(strict=True))
