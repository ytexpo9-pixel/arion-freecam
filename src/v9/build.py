"""Rebuild the standalone Luau script from ordered source fragments."""
from pathlib import Path
import sys

root = Path(__file__).resolve().parent
fragments = sorted(root.glob("*.inc"))
assert [part.name[:2] for part in fragments] == [f"{n:02}" for n in range(13)]
script = b"".join(part.read_bytes() for part in fragments)
target = root.parents[1] / "Arion_Freecam.lua"
if "--check" in sys.argv:
    if target.read_bytes() != script:
        raise SystemExit("Arion_Freecam.lua difiere de src/v9")
else:
    target.write_bytes(script)
print("OK", len(script), "bytes")
