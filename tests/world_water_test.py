"""No original materials bundled; private input and generated DDS fixtures remain distinct."""
import argparse,json,os,struct,subprocess,tempfile
from pathlib import Path
P=Path(__file__).resolve().parents[1]
MAP="hou-pk01"
def put(r,name,b):
    p=r/name;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b);return p
def dds(i):
    b=bytearray(128);b[:4]=b"DDS "
    for off,value in {4:124,8:0x81007,12:128,16:128,20:8192,76:32,80:4,108:0x1000}.items():struct.pack_into("<I",b,off,value)
    b[84:88]=b"DXT1"
    return b+struct.pack("<HHI",(i*1499)&65535,0,0)*1024
def path(i):return f"data/map/cartoon/water/a/a_water{i:02}.dds"
def fixture(root):
    p=b"map/puzzle/water-synthetic.pul"
    b=bytearray(276);b[:4]=struct.pack("<I",1005);b[8:8+len(p)]=p;b[268:276]=struct.pack("<II",8,8)
    put(root,"map/map/hou-pk01.dmap",b+bytes((6*8+4)*8+8))
    b=bytearray(272);b[:6]=b"puzzle";b[8:8+20]=b"ani/cartoonwater.ani";b[264:272]=struct.pack("<II",2,2)
    put(root,p.decode(),b+struct.pack("<HHHH",0,0,65535,0))
    return put(root,"ani/cartoonwater.ani",("[Puzzle0]\nFrameAmount=45\n"+"".join(f"Frame{i}={path(i)}\n" for i in range(45))).encode())
def run(root,env):
    cmd=[opts.godot,"--headless","--audio-driver","Dummy","--path",str(P),"-s","res://tools/world_water_probe.gd","--","--source="+str(root)]
    if opts.supplement and root==opts.source:cmd+=["--supplement="+str(opts.supplement)]
    res=subprocess.run(cmd,text=True,capture_output=True,env=env,timeout=150)
    rows=[s.removeprefix("WORLD_WATER ") for s in res.stdout.splitlines() if s.startswith("WORLD_WATER ")]
    if res.returncode or len(rows)!=1 or "SCRIPT ERROR:" in res.stderr:raise RuntimeError((res.stdout+res.stderr)[-3000:])
    return json.loads(rows[0])
if __name__=="__main__":
    a=argparse.ArgumentParser();a.add_argument("--godot",required=True);a.add_argument("--source",type=Path);a.add_argument("--supplement",type=Path);opts=a.parse_args()
    with tempfile.TemporaryDirectory(prefix="kx-water-fixture-") as parent:
        h=Path(parent);root=h/"owned-fixture";env={**os.environ,"HOME":str(h),"XDG_DATA_HOME":str(h/"runtime"),"XDG_CONFIG_HOME":str(h/"cfg"),"XDG_CACHE_HOME":str(h/"cache")}
        ani=fixture(root);text=ani.read_bytes();n=0
        def chk(q):
            global n
            assert q
            n+=1
        o=run(root,env);chk(o["water"]["placements"]==3 and o["water"]["present"]==0 and o["static_terrain"]["state"]=="failed")
        put(root,path(0),dds(0));o=run(root,env);chk(o["water"]["state"]=="static_incomplete" and o["water"]["missing"]==list(range(1,45)) and o["static_terrain"]["state"]=="ready" and "playback" not in o)
        for i in range(1,45):put(root,path(i),dds(i))
        o=run(root,env);chk(o["water"]["state"]=="animated" and o["water"]["decoded"]==45 and o["playback"]=={"distinct_textures":True,"wraps_at_45":True,"width":128,"height":128})
        override=Path(env["XDG_DATA_HOME"])/"KXOfflineRPG"/"map_water.local.json";override.parent.mkdir(parents=True,exist_ok=True)
        override.write_text('{"enabled":false}');o=run(root,env);chk(o["water"]["state"]=="animation_disabled" and "playback" not in o and o["static_terrain"]["state"]=="ready")
        override.write_text('{"ms_per_frame":0}');o=run(root,env);chk(o["water"]["state"]=="invalid_local_timing" and "playback" not in o and o["static_terrain"]["state"]=="ready")
        override.write_text('{"ms_per_frame":160}');o=run(root,env);chk(o["water"]["ms_per_frame"]==160 and o["playback"]["wraps_at_45"])
        override.unlink()
        put(root,path(7),b'not original frame');o=run(root,env);chk(o["water"]["state"]=="static_invalid_frame" and o["water"]["bad_frame"]==7 and "playback" not in o and o["static_terrain"]["state"]=="ready")
        put(root,path(7),dds(7));ani.write_bytes(text+b'[Puzzle0]\nFrame0='+path(0).encode());o=run(root,env);chk(o["water"]["state"]=="invalid_ani" and o["static_terrain"]["state"]=="failed")
        ani.write_bytes(text.replace(path(12).encode(),path(13).encode()));o=run(root,env);chk(o["water"]["state"]=="static_ani_mismatch" and o["static_terrain"]["state"]=="ready" and "playback" not in o)
        ani.write_bytes(text);(root/path(0)).unlink();os.symlink(root/path(1),root/path(0));o=run(root,env);chk(o["water"]["state"]=="missing_or_invalid_first" and o["static_terrain"]["state"]=="failed")
        print(json.dumps({"synthetic_checks":n,"scope":"original file format, self-made frames, runtime host projections only"},ensure_ascii=False))
        if opts.source:print(json.dumps({"real_local":run(opts.source,env)},ensure_ascii=False))
