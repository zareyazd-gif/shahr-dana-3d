"""Fill selected player-facing Persian Gettext gaps in pinned Luanti."""
import json,re,sys
from pathlib import Path

def read_string(lines,i,tag):
    value=json.loads(lines[i][len(tag):])
    i+=1
    while i<len(lines) and lines[i].startswith('"'):
        value+=json.loads(lines[i]); i+=1
    return value,i

def apply(root):
    path=root/"po/fa/luanti.po"
    data=json.loads(Path(__file__).with_name("engine-player-fa.json").read_text(encoding="utf-8"))
    rows=dict(data)
    assert len(rows)==len(data)
    done=set()
    blocks=path.read_text(encoding="utf-8").split("\n\n")
    for n,b in enumerate(blocks):
        lines=b.splitlines()
        i=next((i for i,l in enumerate(lines) if l.startswith("msgid ")),None)
        if i is None: continue
        key,j=read_string(lines,i,"msgid ")
        if key not in rows: continue
        assert j<len(lines) and lines[j].startswith("msgstr "),key
        old,end=read_string(lines,j,"msgstr ")
        flags=[l for l in lines[:i] if l.startswith("#,")]
        fuzzy=any("fuzzy" in l.split(",") or "fuzzy" in l for l in flags)
        assert not old or fuzzy,key
        assert key not in done,key
        val=rows[key]
        token=lambda s:sorted(re.findall(r"\$[1-9]\d*|%[sd%]",s))
        assert val and token(key)==token(val),key
        prefix=[]
        for line in lines[:j]:
            if line.startswith("#,"):
                f=[x.strip() for x in line[2:].split(",") if x.strip()!="fuzzy"]
                if f: prefix.append("#, "+", ".join(f))
            else: prefix.append(line)
        blocks[n]="\n".join(prefix+["msgstr "+json.dumps(val,ensure_ascii=False)]+lines[end:])
        done.add(key)
    assert done==set(rows),sorted(set(rows)-done)
    path.write_text("\n\n".join(blocks),encoding="utf-8")
    print("PASS:",len(done),"player-facing Persian gettext entries filled")
if __name__=="__main__":
    apply(Path(sys.argv[1]))
