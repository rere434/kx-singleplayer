"""Build a generic 2-byte GBK code-page lookup, solely from Python's standard codec.
This generates no game data, and makes the Godot executable independent of Python."""
from pathlib import Path
import json
pairs=[]
for first in range(0x81,0xff):
    for second in (*range(0x40,0x7f),*range(0x80,0xff)):
        try: pairs.append(ord(bytes((first,second)).decode("gbk")))
        except UnicodeDecodeError: pairs.append(0xfffd)
p=Path(__file__).resolve().parents[1]/"runtime"/"gbk_codepage.json"
p.write_text(json.dumps(''.join(map(chr,pairs)),ensure_ascii=False),encoding='utf-8')
