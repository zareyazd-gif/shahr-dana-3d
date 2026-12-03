"""Validate complete Persian coverage of every pinned upstream Glitch text domain."""
import json, re, sys
from pathlib import Path

def apply(root):
    data = json.loads(Path(__file__).with_name("glitch-extra-fa.json").read_text(encoding="utf-8"))
    data["glitch_dialog"] = json.loads(Path(__file__).with_name("glitch-dialog-fa.json").read_text(encoding="utf-8"))
    domains = {p.stem for p in (root / "mods").glob("*/locale/*.pot")}
    assert set(data) == domains, (sorted(domains-set(data)), sorted(set(data)-domains))
    planned = []
    for domain, rows in data.items():
        locale = root / "mods" / domain / "locale"
        pot = (locale / (domain + ".pot")).read_text(encoding="utf-8")
        ids = set()
        for match in re.finditer(r'^msgid ("(?:[^"\\]|\\.)*")(?:\n("(?:[^"\\]|\\.)*"))*', pot, re.M):
            lines = match.group(0).splitlines()
            msg = json.loads(lines[0][6:]) + "".join(json.loads(x) for x in lines[1:])
            if msg:
                ids.add(msg)
        keys = {a for a,b in rows}
        assert len(keys) == len(rows), domain
        assert keys == ids, (domain, sorted(ids-keys), sorted(keys-ids))
        out = ["# textdomain: " + domain]
        for a,b in rows:
            assert b and not any(c in a+b for c in "\r\n="), (domain,a)
            assert sorted(re.findall(r"@[1-9]",a)) == sorted(re.findall(r"@[1-9]",b)), (domain,a)
            out.append(a+"="+b)
        planned.append((locale / (domain+".fa.tr"), "\n".join(out)+"\n"))
    for path, content in planned:
        path.write_text(content, encoding="utf-8")
        print(path.relative_to(root))

if __name__ == "__main__":
    apply(Path(sys.argv[1]))
