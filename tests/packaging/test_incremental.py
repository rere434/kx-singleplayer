"""Exercise patch builder using only invented fixture bytes; does not export any Godot project."""
import contextlib,hashlib,io,json,tempfile,zipfile
from pathlib import Path
from make_incremental import build
def h(b):return hashlib.sha256(b).hexdigest()
def sample(p,ex=b'MOCK ENGINE',pck=b'OLD PCK',new=False):
    payload={'KXOffline.exe':ex,'KXOffline.pck':pck,'Godot-LICENSES.txt':b'mock','先读我-Windows试玩说明.md':b'mock2'}
    docs={'docs/windows-export.md':h(payload['先读我-Windows试玩说明.md'])}
    if new:payload['tools/example.py']=b'not executed';docs['tools/example.py']=h(payload['tools/example.py'])
    m={'output':{n:{'sha256':h(payload[n]),'bytes':len(payload[n])} for n in ('KXOffline.exe','KXOffline.pck')},'support_files':docs}
    payload['export-manifest.json']=json.dumps(m,sort_keys=True).encode()
    with zipfile.ZipFile(p,'w') as z:
        for n,b in payload.items():z.writestr(n,b)
def main():
    with tempfile.TemporaryDirectory() as d:
        r=Path(d);old=r/'a.zip';new=r/'b.zip';dest=r/'delta.zip'
        sample(old);sample(new,pck=b'NEW PCK',new=True)
        with contextlib.redirect_stdout(io.StringIO()) as io0:build(old,new,dest,'Sample')
        rep=json.loads(io0.getvalue());assert rep['verified_identical_to_full']==6;assert rep['size']<20*1024*1024
        with zipfile.ZipFile(dest) as dz:
            assert 'KXOffline-Update/payload/KXOffline.exe' not in dz.namelist()
            assert len(dz.namelist())==6
            assert h(dz.read('KXOffline-Update/plan.json')).encode() in dz.read('KXOffline-Update/Upgrade-Package.cmd')
        try:build(old,new,dest,'Sample')
        except ValueError:pass
        else:raise AssertionError('overwrote destination')
        e=r/'changed-exe.zip';sample(e,ex=b'DIFFERENT ENGINE',pck=b'NEW PCK',new=True)
        try:build(old,e,r/'x.zip','Sample')
        except ValueError as x:assert 'EXE is different' in str(x)
        else:raise AssertionError('refused incompatible engine')
        assert not (r/'x.zip').exists()
    print('INCREMENTAL_SYNTHETIC_PASS: 6/6 rebuilt byte-identical; unchanged EXE not sent; plan digest present; no overwrite; changed engine rejected.')
if __name__=='__main__':main()
