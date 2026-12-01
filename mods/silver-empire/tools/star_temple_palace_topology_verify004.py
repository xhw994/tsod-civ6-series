"""Run the independent topology verifier against v004 measured delivery paths."""
from pathlib import Path
root=Path(__file__).resolve().parents[1]
code=(root/'tools/star_temple_palace_topology_verify003.py').read_text(encoding='utf-8')
code=code.replace('inspection/v003','inspection/v004')
exec(compile(code,str(root/'tools/star_temple_palace_topology_verify003.py')+' [v004 paths]','exec'),globals())
