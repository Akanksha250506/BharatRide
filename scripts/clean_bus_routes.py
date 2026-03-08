import json
import sys
from pathlib import Path

IN = Path('assets/osm/334186982-BEST-Bus-Route_yourgpt.json')
OUT = Path('assets/osm/334186982-BEST-Bus-Route_yourgpt.fixed.json')

if not IN.exists():
    print(f'Input file not found: {IN}')
    sys.exit(1)

raw = IN.read_text(encoding='utf-8')
objects = []
depth = 0
start = -1
for i, ch in enumerate(raw):
    if ch == '{':
        if depth == 0:
            start = i
        depth += 1
    elif ch == '}':
        depth -= 1
        if depth == 0 and start != -1:
            obj = raw[start:i+1]
            try:
                decoded = json.loads(obj)
                objects.append(decoded)
            except Exception as e:
                # try to be forgiving: replace single quotes, remove stray trailing commas
                try:
                    cleaned = obj.replace("\'", '"')
                    decoded = json.loads(cleaned)
                    objects.append(decoded)
                except Exception:
                    # skip malformed
                    pass
            start = -1

print(f'Found {len(objects)} JSON objects')
if objects:
    OUT.write_text(json.dumps(objects, indent=2, ensure_ascii=False), encoding='utf-8')
    print(f'Wrote cleaned file: {OUT}')
else:
    print('No objects extracted. Please inspect the source file manually.')

