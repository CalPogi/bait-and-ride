"""Builds all the fish for the design board, four parts at a time, and puts the parts together: python build_all.py OUT
Each part is a whole sheet of 15 fish, or one sculpted fish, so the result is the same as one long run of build.py."""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

here, out = os.path.dirname(os.path.abspath(__file__)), os.path.abspath(sys.argv[1])
os.makedirs(out, exist_ok=True)
names = subprocess.run([sys.executable, "-c", "from uncommons import SCULPTED as S; "
                        "print(*S)"], cwd=here, capture_output=True, text=True, check=True).stdout.split("\n")[-2].split()
import re  # noqa: E402
roster, on = [], False
for line in open(os.path.join(here, "../../game/src/shared/Data/Fish.luau")):  # as in build.py
    if m := re.match(r'add\((\d), "[^"]+", "(\w+)"', line):
        on = m[1] == "0"
    if on:
        roster += [n for n, _ in re.findall(r'\{ "([a-z-]+)", "([^"]+)"', line)]
parts = [[n] for n in names] + [[n for n in roster[i : i + 15] if n not in names] for i in range(0, len(roster), 15)]
parts = [p for p in parts if p]
env = {**os.environ, "OMP_NUM_THREADS": "1", "OPENBLAS_NUM_THREADS": "1"}
with tempfile.TemporaryDirectory() as tmp:
    def run(i):
        d = os.path.join(tmp, str(i))
        p = subprocess.run([sys.executable, "build.py", d, "--board", d, "--fish", ",".join(parts[i])], cwd=here, env=env, capture_output=True, text=True)
        bad = [q for q in (p.stdout + p.stderr).split("\n") if "Error" in q]
        if p.returncode or bad:
            print(parts[i], *(bad or [p.stderr[-1500:]]), sep="\n")
        return p.returncode
    with ThreadPoolExecutor(4) as pool:
        if any(pool.map(run, range(len(parts)))):
            sys.exit("a part failed")
    bundles = {}
    for i in range(len(parts)):
        d = os.path.join(tmp, str(i))
        for f in os.listdir(d):
            if f.endswith(".webp"):
                shutil.copy(os.path.join(d, f), out)
            elif re.fullmatch(r"fish-\d+\.json", f):
                bundles.setdefault(f, {}).update(json.load(open(os.path.join(d, f))))
    shutil.copy(os.path.join(tmp, "0", "fish-core.json"), out)
    for f, fish in bundles.items():
        json.dump({n: fish[n] for n in roster if n in fish}, open(os.path.join(out, f), "w"), separators=(",", ":"))
print(sum(map(len, bundles.values())), "fish")
