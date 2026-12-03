"""Verify the actual Gradle-produced asset ZIP, never an APK."""
import gettext
import hashlib
import io
import json
import sys
import zipfile
from pathlib import Path

engine=Path(sys.argv[1])
archive=engine/"android/app/src/main/assets/assets.zip"
assert archive.is_file(),archive
manifest=Path(sys.argv[2])
rows=manifest.read_text(encoding="utf-8").splitlines()
with zipfile.ZipFile(archive) as z:
    names=[i.filename for i in z.infolist() if not i.is_dir()]
    assert len(names)==len(set(names)), "duplicate archive member"
    members=set(names)
    assert not any(".git" in Path(n).parts or n.endswith(".apk") for n in names)
    assert not any("dana_smoke" in Path(n).parts for n in names)
    assert z.testzip() is None,"corrupt archive"
    # Gradle/Ant default excludes omit these exact version-control metadata files.
    # Do not skip any runtime, license, hidden configuration or other game file.
    vcs_metadata={".gitattributes",".gitignore",".gitmodules"}
    excluded=[]
    checked=0
    for row in rows:
        digest,rel=row.split("  ",1)
        name="games/glitch/"+rel
        if Path(rel).name in vcs_metadata:
            if name not in members:
                excluded.append(rel)
                continue
        checked+=1
        assert name in members,("missing game file",name)
        assert hashlib.sha256(z.read(name)).hexdigest()==digest,("different game file",name)
    for rel in ("fonts/Dana-Regular.ttf","fonts/Dana-Bold.ttf",
                "builtin/mainmenu/tab_dana.lua","builtin/mainmenu/init.lua",
                "textures/base/pack/dana_menu_background.png",
                "textures/base/pack/dana_robot_face.png"):
        assert z.read(rel)==(engine/rel).read_bytes(),rel
    catalog=gettext.GNUTranslations(io.BytesIO(z.read("locale/fa/LC_MESSAGES/luanti.mo")))
    translations=json.loads(Path("education/rtl/engine-player-fa.json").read_text(encoding="utf-8"))
    for key,value in translations:
        assert catalog.gettext(key)==value,key
    locales=[n for n in names if n.startswith("games/glitch/mods/") and n.endswith(".fa.tr")]
    assert len(locales)==13,locales
    assert checked>0 and checked+len(excluded)==len(rows)
    print("Excluded VCS metadata:",excluded)
    print("PASS:",checked,"game files, 13 Persian game catalogs,",len(translations),
          "engine translations, launcher and fonts verified in actual Gradle assets.zip")
print("assets.zip SHA256:",hashlib.sha256(archive.read_bytes()).hexdigest())
