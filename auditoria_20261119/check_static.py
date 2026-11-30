from pathlib import Path
import re, hashlib, json
p=Path(__file__).resolve().parent.parent
files=list(p.glob('*.v'))+list(p.glob('*.qsf'))+list(p.glob('*.qpf'))+list(p.glob('*.sdc'))+list(p.glob('*.cdf'))+list((p/'esp32').rglob('*.ino'))+list((p/'esp32').rglob('*.h'))+list((p/'esp32').rglob('*.html'))
(p/'auditoria_20261119/fontes_sha256.json').write_text(json.dumps({str(f.relative_to(p)):hashlib.sha256(f.read_bytes()).hexdigest() for f in files},indent=2),encoding='utf-8')
q=(p/'ProjectFPGAESP.qsf').read_text()
sources=re.findall(r'-name VERILOG_FILE (\S+)',q)
assert all((p/f).exists() for f in sources)
pins=re.findall(r'set_location_assignment (\S+) -to (\S+)',q)
assert len(set(n for _,n in pins))==len(pins)
assert len(set(n for n,_ in pins))==len(pins)
fitted=(p/'ProjectFPGAESP.pin').read_text()
for pin,node in pins:
    m=re.search(r'^\s*'+re.escape(node)+r'\s*:\s*(\w+)\s*:\s*(?:input|output)',fitted,re.M)
    assert m and m[1]==pin.removeprefix('PIN_'),(node,pin,m)
print(f'PASS: {len(sources)} arquivos Verilog e {len(pins)} pinos QSF conferidos no Fitter')
h=(p/'esp32/de10_multifuncional/index_html.h').read_text(encoding='utf-8-sig')
html=h.split('R"PAGE(',1)[1].split(')PAGE"',1)[0].strip()
offline=(p/'esp32/de10_multifuncional/interface_mobile.html').read_text(encoding='utf-8-sig').strip()
print('HTML offline igual ao embarcado:', html==offline)
scripts=re.findall(r'<script>(.*?)</script>',html,re.S)
(p/'auditoria_20261119/page.js').write_text('\n'.join(scripts),encoding='utf-8')
ids=re.findall(r'\bid="([^"]+)"',html)
assert len(ids)==len(set(ids)), 'IDs HTML duplicados'
print('PASS: IDs HTML unicos; JavaScript extraido para verificacao')
