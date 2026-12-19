"""Create only the Local and Workshop packages, then read back both ZIPs."""
from hashlib import sha256
from pathlib import Path
import json
import re
import struct
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

if not __debug__:
    raise SystemExit("Run with assertions enabled")

root = Path(__file__).resolve().parents[1]
src = root / "BaseBoxMerge"
info = json.loads((src / "Info.json").read_text(encoding="utf-8"))
version = info["Version"]
assert re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version)
assert info["PackageName"] == src.name and info["Author"] == "lzl-future"
assert info["Dependencies"] == ["UE4SSExperimentalPW"] and not info["DebugMode"]
assert info["InstallRule"] == [{"Type": "Lua", "Targets": ["./Scripts"]}]
modules = set("""
    bbm_canvas bbm_config bbm_controller bbm_execute
    bbm_keys bbm_plan bbm_read bbm_rules
    bbm_view bbm_visibility bbm_world main
""".split())
assert {p.stem for p in (src / "Scripts").glob("*.lua")} == modules
files = ["Info.json", "Credits.txt", "thumbnail.png"]
files += ["Scripts/" + m + ".lua" for m in sorted(modules)]
extras = [
    "README.md", "Workshop.md", "Manage-BaseBoxMerge.ps1",
    "docs/Development.md", "docs/Release-v" + version + ".md",
    "art/panel.png", "art/keyset.png",
]


def read(folder, key):
    path = folder / key
    assert path.resolve().is_relative_to(folder.resolve()) and path.is_file(), key
    assert not key.startswith((".", "/", "\\")) and ".." not in key
    return path.read_bytes()


payload = {name: read(src, name) for name in files}
for name, data in payload.items():
    if name.endswith(".lua"):
        script = data.decode("utf-8")
        imports = set(re.findall(r'require\("([^"]+)"\)', script))
        assert imports <= modules, (name, imports - modules)
        assert "pe_" not in script and "PalEase" not in script and "GetInventoryData" not in script
assert version.encode() in payload["Credits.txt"]
assert ("ready " + version + " |").encode() in payload["Scripts/main.lua"]
assert b"github.com/lzl-future" in payload["Scripts/main.lua"]
cover = payload[info["Thumbnail"]]
assert cover.startswith(b"\x89PNG\r\n\x1a\n") and len(cover) < 1024 * 1024
assert struct.unpack(">II", cover[16:24]) == (512, 512)

local = {src.name + "/" + name: data for name, data in payload.items()}
local.update({name: read(root, name) for name in extras})
out = root / "dist"
out.mkdir(exist_ok=True)
assert out.resolve().parent == root
checksums = []
for variant, entries in [("Workshop", payload), ("Local", local)]:
    target = out / f"{src.name}-{version}-{variant}.zip"
    with ZipFile(target, "w") as z:
        for name, data in entries.items():
            entry = ZipInfo(name)
            entry.create_system = 0
            entry.compress_type = ZIP_DEFLATED
            z.writestr(entry, data)
    with ZipFile(target) as z:
        assert z.testzip() is None and z.namelist() == list(entries)
        for name, data in entries.items():
            assert z.read(name) == data
    checksums.append(f"{sha256(target.read_bytes()).hexdigest()}  {target.name}")
    print("PASS", target.name, len(entries), "files,", target.stat().st_size, "bytes")

(out / f"{src.name}-{version}-SHA256.txt").write_text("\n".join(checksums) + "\n", encoding="ascii")
