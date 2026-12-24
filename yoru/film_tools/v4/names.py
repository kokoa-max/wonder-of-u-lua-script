import re, sys
s = open(sys.argv[1]).read()
code = re.sub(r'--\[\[.*?\]\]', '', s, flags=re.S)
code = '\n'.join(re.sub(r'--.*$', '', l) if '"' not in l.split('--')[0] or l.split('--')[0].count('"') % 2 == 0 else l for l in code.split('\n'))
cfg = code[:code.index('\nlocal SHAPE')] if '\nlocal SHAPE' in code else code[:40000]
defd = set(re.findall(r'\b([A-Z][A-Z0-9_]*)\s*=', cfg))
used = set(re.findall(r'CONFIG\.([A-Z_0-9]+)', code))
print('CONFIG used but not defined:', sorted(u for u in used if u not in defd and u not in ('TEX_PX',)))
print('CONFIG defined but not used:', sorted(d for d in defd if d not in used and not re.search(r'[."\[]' + d + r'\b', code[len(cfg):])))
kd = set(re.findall(r'function K\.(\w+)', code)) | set(re.findall(r'\bK\.(\w+)(?:\s*,\s*K\.\w+)*\s*=[^=]', code)) | set(re.findall(r'K\.(\w+)(?=[^=\n]*=\s*partPos)', code))
for m in re.findall(r'^((?:K\.\w+,\s*)+K\.\w+)\s*=', code, re.M): kd |= set(re.findall(r'K\.(\w+)', m))
ku = set(re.findall(r'\bK\.(\w+)', code))
print('K used but not defined:', sorted(ku - kd)); print('K defined, never used:', sorted(k for k in kd if len(re.findall(r'\bK\.%s\b' % k, code)) < 2))
for i, l in enumerate(s.split('\n')):
    c = l.split('--')[0]
    if re.search(r'#\w', re.sub(r'"[^"]*"', '', c)): print('uses #:', i + 1, l.strip()[:120])
