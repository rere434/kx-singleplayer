#!/usr/bin/env python3
"""Build a private-data-free side-by-side upgrade from two *verified exports*; never export or execute a game."""
import argparse,hashlib,io,json,os,re,sys,tempfile,zipfile
from pathlib import Path
def digest(b):return hashlib.sha256(b).hexdigest()
LIM=20<<20
def safe(rel):
    parts=rel.split('/')
    return (0<len(rel)<220 and len(parts)<12 and not any(x in ('','.','..') or x.endswith(('.',' ')) for x in parts)
            and not re.search(r'[:\\\x00-\x1f<>"|?*]',rel) and not any(x.split('.')[0].upper() in {'CON','PRN','AUX','NUL',*[t+str(i) for t in ('COM','LPT') for i in range(1,10)]} for x in parts))
def get_index(z):
    ns=z.namelist()
    if len(ns)>128 or len(ns)!=len(set(n.casefold() for n in ns)) or not all(safe(s) for s in ns):raise ValueError('invalid/ambiguous export paths')
    for item in z.infolist():
        if item.file_size>164<<20 or item.is_dir() or item.external_attr>>28==10: raise ValueError('unexpected source archive entry')
    required={'KXOffline.exe','KXOffline.pck','export-manifest.json','Godot-LICENSES.txt'}
    if not required.issubset(ns):raise ValueError('expected a checked Windows export, not source or arbitrary ZIP')
    m=json.loads(z.read('export-manifest.json')); hf=m['support_files']
    allow=required|{k for k in hf if k!='docs/windows-export.md'}|{'先读我-Windows试玩说明.md'}
    if set(ns)!=allow:raise ValueError('export contains unexpected or missing entries relative to its manifest')
    checks={n:digest(z.read(n)) for n in ns}
    for n in ('KXOffline.exe','KXOffline.pck'):
        if checks[n]!=m['output'][n]['sha256'] or z.getinfo(n).file_size!=m['output'][n]['bytes']:raise ValueError('binary differs from export manifest '+n)
    for n,h in hf.items():
        if checks['先读我-Windows试玩说明.md' if n=='docs/windows-export.md' else n]!=h:raise ValueError('helper differs from manifest '+n)
    return checks
def build(old,new,out,tag):
    a,b,zpath=map(lambda p:Path(p).resolve(),(old,new,out))
    if zpath in (a,b) or zpath.exists() or not re.fullmatch('[A-Za-z0-9_-]{1,32}',tag):raise ValueError('choose a new output ZIP and a safe short version label')
    with zipfile.ZipFile(a) as base,zipfile.ZipFile(b) as newer:
        oldhash=get_index(base);newhash=get_index(newer)
        if oldhash['KXOffline.exe']!=newhash['KXOffline.exe']:raise ValueError('new Windows EXE is different: a PCK-only update is unsafe; publish full release instead')
        plan={'label':tag,'basePck':oldhash['KXOffline.pck'],'files':[{'path':n,'sha256':h,'changed':oldhash.get(n)!=h} for n,h in sorted(newhash.items())]}
        changed=[v['path'] for v in plan['files'] if v['changed']]
        if 'KXOffline.exe' in changed or 'KXOffline.pck' not in changed:raise ValueError('not a PCK-only generation change')
        pl=(json.dumps(plan,ensure_ascii=True,indent=2)+'\n').encode()
        # All PowerShell is owned source in this script; online/downloaded / old user scripts are never executed.
        # Use inline -Command instead of requiring unrestricted .ps1 execution policy.
        ps="""
$ErrorActionPreference='Stop'; $working=(Get-Location).ProviderPath; $base=([IO.DirectoryInfo]$working).Parent.FullName; $parent=([IO.DirectoryInfo]$base).Parent; $stage=$null;
try {
 if ($null -eq $parent) { throw 'Extract your old game into a normal folder first.' };
 $planPath=Join-Path $working 'plan.json';
 function Hash-Sha([string]$p) { if (-not [IO.File]::Exists($p)) { throw ('Missing file: '+$p) }; return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLowerInvariant() };
 if ((Hash-Sha $planPath) -ne '__PLAN_SHA__') { throw 'Update plan mismatch. Please extract the original update ZIP again.' };
 $plan=Get-Content -LiteralPath $planPath -Encoding UTF8 -Raw | ConvertFrom-Json;
 $result=Join-Path $parent.FullName ('KXOffline-'+$plan.label);
 if (Test-Path -LiteralPath $result) { throw ('Output folder already exists: '+$result+'. Nothing is overwritten.') };
 if ((Hash-Sha (Join-Path $base 'KXOffline.pck')) -ne $plan.basePck) { throw 'Wrong or modified base game. Extract this update into the exact M1 game folder.' };
 $stage=Join-Path $parent.FullName ('.kx-upgrade-'+[guid]::NewGuid().ToString('N')); [void][IO.Directory]::CreateDirectory($stage);
 foreach ($f in $plan.files) {
   $source=if ($f.changed) { Join-Path (Join-Path $working 'payload') $f.path } else { Join-Path $base $f.path };
   if ((Hash-Sha $source) -ne $f.sha256) { throw ('Wrong or modified file: '+$f.path) };
   $to=Join-Path $stage $f.path; [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to)); [IO.File]::Copy($source,$to,$false);
   if ((Hash-Sha $to) -ne $f.sha256) { throw ('Copy verification failed: '+$f.path) };
 }; [IO.Directory]::Move($stage,$result); $stage=$null; Write-Host ('OK: completed. No game was started. New folder: '+$result); exit 0
} catch { Write-Host ('Upgrade failed: '+$_.Exception.Message); exit 1 } finally { if ($stage -and [IO.Directory]::Exists($stage)) { [IO.Directory]::Delete($stage,$true) } }
"""
        cmd=('@echo off\r\nsetlocal DisableDelayedExpansion\r\npushd "%~dp0" || exit /b 1\r\npowershell.exe -NoLogo -NoProfile -NonInteractive -Command "'+' '.join(s.strip() for s in ps.splitlines()).replace('__PLAN_SHA__',digest(pl))+'"\r\nset "rc=%errorlevel%"\r\npopd\r\npause\r\nexit /b %rc%\r\n').encode('ascii')
        readme=f"""已经有指定 M1 包的用户才能使用本升级。新版本：{tag}。
1. 关闭游戏，找到同时有 KXOffline.exe 和 KXOffline.pck 的旧 M1 游戏文件夹。
2. 用“解压到此处”将升级 ZIP 解到这个文件夹中。层级必须是“旧游戏文件夹／KXOffline-Update／Upgrade-Package.cmd”；不要再套一层压缩包名。
3. 双击 Upgrade-Package.cmd。无管理员/联网/Python 依赖；它不会运行游戏。程序核对旧 PCK、保留文件和新文件的 SHA256，逐一复制验证，在旧目录旁建立新的 KXOffline-{tag} 文件夹。
4. 显示 OK 后从这个新目录运行。原目录、原 EXE、原文件都保留；脚本不会复制、修改或检查 AppData 中的存档与本地外部素材。打开任一客户端可能写入同一用户数据；在试新版前可自行备份 %APPDATA%\\KXOfflineRPG。玩家进度兼容性以本版独立测试的存档类型为准，不保证比本次更早或任意修改存档。
5. 如果提示旧版本不符/文件被改，请用正确的完整旧包或下载新的完整包。如目标已存在，脚本拒绝覆盖，请换个干净的测试位置。无需重下原资源或重新安装运行时。
"""
        with tempfile.TemporaryDirectory(dir=zpath.parent) as d:
            tmp=Path(d)/'delta.zip'
            with zipfile.ZipFile(tmp,'w',zipfile.ZIP_DEFLATED,compresslevel=7) as z:
                pre='KXOffline-Update/'
                z.writestr(pre+'plan.json',pl);z.writestr(pre+'Upgrade-Package.cmd',cmd);z.writestr(pre+'先读我-增量更新.txt',readme.replace('\n','\r\n').encode('utf-8-sig'))
                for n in changed:z.writestr(pre+'payload/'+n,newer.read(n))
            if tmp.stat().st_size>=LIM:raise ValueError('update is not smaller than 20 MiB')
            with zipfile.ZipFile(tmp) as delta:
                if delta.testzip() is not None:raise ValueError('corrupt delta')
                for f in plan['files']:
                    data=delta.read(pre+'payload/'+f['path']) if f['changed'] else base.read(f['path'])
                    if digest(data)!=f['sha256'] or data!=newer.read(f['path']):raise ValueError('standalone reconstruction mismatch '+f['path'])
            # Exclusive publication, not an overwrite.
            with zpath.open('xb') as dest:dest.write(tmp.read_bytes())
    print(json.dumps({'update':str(zpath),'size':zpath.stat().st_size,'sha256':digest(zpath.read_bytes()),'base_exe_sha256':oldhash['KXOffline.exe'],'base_pck_sha256':oldhash['KXOffline.pck'],'target_pck_sha256':newhash['KXOffline.pck'],'verified_identical_to_full':len(newhash),'payload':changed,'windows_executed':False},ensure_ascii=False))
def main():
    a=argparse.ArgumentParser(description=__doc__);a.add_argument('--base',required=True);a.add_argument('--full',required=True);a.add_argument('--out',required=True);a.add_argument('--label',required=True)
    q=a.parse_args();build(q.base,q.full,q.out,q.label)
if __name__=='__main__':main()
