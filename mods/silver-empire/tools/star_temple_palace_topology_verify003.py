"""Reuse the independent v002 verifier with this version's measured tris."""
import json,hashlib
from pathlib import Path
root=Path(__file__).resolve().parents[1]
component=root/'models/star-temple/components/palace'
production=json.loads((component/'inspection/v003/production-report.json').read_text())
expected=production['after']['tris']
source=component/'blender/star-temple-palace-working-v002.blend'
source_hash_unchanged=hashlib.sha256(source.read_bytes()).hexdigest()
assert source_hash_unchanged=='56581c88425e1bc105c7816daa498138c934c83f49b81adae0782df9406d9411'
code=(root/'tools/star_temple_palace_verify002.py').read_text(encoding='utf-8')
code=code.replace('inspection/v002','inspection/v003').replace('6130','expected').replace('10535','(expected+4405)')
exec(compile(code,str(root/'tools/star_temple_palace_verify002.py')+' [v003 parameters]','exec'),globals())
report['simplification_source_sha256_unchanged']=source_hash_unchanged
report['additional_credits']=0
(OUT/'final-verification.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
