"""One opt-in, independently reviewed 5670 pet identity. No network or writes.

PID 15 is a multi-source identity adjudication, NOT an explicit official PID
foreign key. Revalidate every relationship before returning any bridge record.
"""
from __future__ import annotations
import csv
import hashlib
import io
import re
from pathlib import Path
from compare_resource_tree import local
from check_battle_slots import load

PID=15
TYPE="100700"
PLACEHOLDER="424100"
EGG="10100700"
LOOK="442"
NAME="魔灯"
SCHEMA="kx.reviewed-species-bridge/1"
DETAIL="https://kx.99.com/guide/petbd/pet.shtml?pid=15"
PORTRAIT="https://img8.99.com/kx/images/guide/hsbd/head/head15.jpg"
# Hashes of the two actual, privately viewed portrait files. No pixel assets
# belong in this repository. The artwork is corroboration, not the only proof.
OFFICIAL_PORTRAIT_SHA="e8d92effea64eeb1fd401ca6f957dd23406724a310897031593b2efd21bb50bf"
LOCAL_PORTRAIT_SHA="28c36d9a06b3c51563304f92b08b48f317f52f85b226dbceeb1ce3b5d32bfe97"
LOCAL={"hp":[8,280],"mp":[5,100],"attack":[3,100],"defense":[1,54],"agility":[2,112],"luck":[0,100]}
OFFICIAL={**LOCAL,"agility":[1,77]}
COLS={"hp":2,"mp":5,"attack":8,"defense":11,"agility":17,"luck":14}
LABELS={"hp":"生命","mp":"法力","attack":"攻击","defense":"防御","agility":"敏捷","luck":"幸运"}
FILES={"version.dat":256,"ini/EudemonType.ini":4<<20,"ini/SynPetEgg.ini":1<<20,"ini/BuyEggType.ini":1<<20,"ini/sdb_tsv/ItemType.tsv":16<<20,"ini/monstertype.ini":8<<20,"ani/EudemonFace.ani":4<<20,"data/eudemonface/00442.dds":2<<20}

def require(ok,msg):
    if not ok:raise ValueError("魔灯多源核对未通过，不自动应用宝典桥："+msg)
def digest(b):return hashlib.sha256(b).hexdigest()
def decode(data):
    try:return data.decode("utf-8-sig")
    except UnicodeDecodeError:return data.decode("gb18030")
def text_rows(data):
    return [l.split() for l in decode(data).splitlines() if l.strip()]
def read_bounds(row):
    require(len(row)>=81,"客户端物种字段不足")
    out={}
    for k,c in COLS.items():
        v=[row[c].strip(),row[c+1].strip()]
        require(all(x.isascii() and x.isdecimal() for x in v),"客户端初始区间不是合法整数")
        out[k]=list(map(int,v))
        require(0<=out[k][0]<=out[k][1]<=100000,"客户端初始区间越界")
    return out

def review(root:Path,tables:dict):
    require(root is not None,"需要明确已展开本机资源根")
    root=local(root,True)
    top=tables["幻兽总表"].get((str(PID),),{}).get("values",{})
    bounds=tables["初始属性上下限"].get((str(PID),),{}).get("values",{})
    require(top.get("幻兽名称")==NAME and top.get("类别")=="海洋系" and top.get("地点字段类型")=="蛋宠乐园" and top.get("背景与详情链接")==DETAIL and top.get("头像链接")==PORTRAIT,"宝典身份、详情或头像来源改变")
    require(bounds.get("幻兽名称")==NAME and bounds.get("详情链接")==DETAIL,"宝典初始表身份改变")
    actual={}
    for key,label in LABELS.items():
        raw=[bounds.get("初始"+label+"下限"),bounds.get("初始"+label+"上限")]
        require(all(isinstance(v,str) and v.isascii() and v.isdecimal() for v in raw),"宝典初始区间缺失或非整数")
        actual[key]=list(map(int,raw))
    require(actual==OFFICIAL,"宝典已复核初始值改变；需另行复核，而非默默沿旧关系")
    contents={rel:load(root,rel,cap) for rel,cap in FILES.items()}
    require(contents["version.dat"].decode("ascii").strip()=="5670","客户端版本不是5670")
    types=contents["ini/EudemonType.ini"];encoding="utf-8-sig"
    try:types.decode(encoding)
    except UnicodeDecodeError:encoding="gb18030"
    named=[];typed=[]
    for b in types.split(b"\n"):
        a=b.decode(encoding).rstrip("\r").split("\t")
        if len(a)>1 and (a[1]==NAME or a[0] in [TYPE,PLACEHOLDER]):
            named.append(a[0])
            if a[0]==TYPE:typed.append((b,a))
            elif a[0]==PLACEHOLDER:require(a[1]==NAME and read_bounds(a)=={k:[0,0] for k in COLS} and a[79:81]==[LOOK,LOOK],"同名NPC占位行不再是原复核对象")
    require(sorted(named)==sorted([TYPE,PLACEHOLDER]) and len(typed)==1,"同名或类型号不唯一")
    raw,row=typed[0];require(row[1]==NAME and row[79:81]==[LOOK,LOOK] and read_bounds(row)==LOCAL,"客户端物种身份、原外观或原初始区间改变")
    work=[a for a in text_rows(contents["ini/SynPetEgg.ini"]) if TYPE in a or PLACEHOLDER in a or EGG in a]
    require(work==[[TYPE,"5","150",EGG]],"工坊显式物种→蛋物品外键不吻合")
    buy=[a for a in text_rows(contents["ini/BuyEggType.ini"]) if NAME in a or EGG in a]
    require(buy==[[NAME,EGG,"2"]],"原购蛋表未核唯一同名同蛋")
    items=csv.DictReader(io.StringIO(decode(contents["ini/sdb_tsv/ItemType.tsv"])),delimiter="\t")
    require(items.fieldnames and len(set(items.fieldnames))==len(items.fieldnames) and {"uID","szName"}<=set(items.fieldnames),"原物品表表头不符")
    eggs=[a for a in items if a.get("uID")==EGG]
    require(len(eggs)==1 and eggs[0].get("szName")==NAME+"蛋","原蛋物品身份不唯一")
    mobs=text_rows(contents["ini/monstertype.ini"])
    real=[a for a in mobs if len(a)>=3 and a[:3]==["10032",NAME,TYPE]]
    placeholder=[a for a in mobs if len(a)>=3 and a[2]==PLACEHOLDER]
    require(len(real)==1 and placeholder and all(a[1]!=NAME for a in placeholder) and any(a[1]=="冰魔鱼" for a in placeholder),"原怪物身份或同名NPC占位使用改变")
    ani=decode(contents["ani/EudemonFace.ani"]).replace("\r","")
    frames=re.findall(r"(?m)^\[Face442\]\s*\n([^\[]+)",ani,re.I)
    require(len(frames)==1 and frames[0].splitlines()[:2]==["FrameAmount=4","Frame0=data/EudemonFace/00442.dds"],"原ANI头像映射改变")
    require(digest(contents["data/eudemonface/00442.dds"])==LOCAL_PORTRAIT_SHA,"原头像字节与实看样本不吻合")
    source_ref="多源人工复核（非官网PID外键）："+DETAIL+"；原5670 SynPetEgg.ini 100700→10100700、BuyEggType/ItemType魔灯蛋、monstertype 10032、EudemonFace Face442；官网头像与本机原头像同类蓝灯鱼；424100为全零NPC占位。"
    proof={"schema":SCHEMA,"kind":"reviewed_multisource","official_pid":PID,"client_type":TYPE,"client_version":"5670","official_foreign_key":False,"source_ref":source_ref,"official_portrait_url":PORTRAIT,"official_portrait_sha256":OFFICIAL_PORTRAIT_SHA,"client_row_sha256":digest(raw),"source_hashes":{k:digest(v) for k,v in contents.items()},"placeholder_excluded":PLACEHOLDER}
    report={"ok":True,"mode":"reviewed_preview","writes":False,"old_saves_rewritten":False,"proof":proof,"local_bounds":LOCAL,"official_bounds":OFFICIAL,"differences":{k:{"client":LOCAL[k],"codex":OFFICIAL[k]} for k in COLS if LOCAL[k]!=OFFICIAL[k]}}
    bridge={"source_ref":source_ref,"species_type_id":TYPE,"client_version":"5670","bound_semantics":"individual_initial_integer_points"}
    for k,pair in LOCAL.items():
        bridge["initial_"+k+"_min"]=str(pair[0]);bridge["initial_"+k+"_max"]=str(pair[1])
    return {PID:(0,bridge)},proof,report
