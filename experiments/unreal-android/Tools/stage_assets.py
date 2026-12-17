from pathlib import Path
from subprocess import check_output
import sys, hashlib
base="2d4275ae5a079bf623bee040136c581647e47ffd"
project=Path(__file__).resolve().parents[1]
repo=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else project.parents[1]
files={
 "knight.glb":"assets/characters/knight/knight.glb",
 "knight-provenance.json":"assets/characters/knight/PROVENANCE.json",
 "skybridge_gateway.glb":"assets/replacement_batch01/original/skybridge_gateway.glb",
 "relic_waystone.glb":"assets/replacement_batch01/original/relic_waystone.glb",
 "ART_PROVENANCE.json":"assets/ART_PROVENANCE.json",
 "lamont-labs-original.txt":"assets/licenses/lamont-labs-original.txt",
 "quaternius-CC0.txt":"assets/licenses/quaternius-CC0.txt",
}
dest=project/"Imports"
dest.mkdir(exist_ok=True)
for name,p in files.items():
    data=check_output(["git","-C",str(repo),"show",base+":"+p])
    if name.endswith(".glb") and data[:4]!=b"glTF": raise RuntimeError(f"{name} is not a binary glTF")
    (dest/name).write_bytes(data)
    print(hashlib.sha256(data).hexdigest(),name)
