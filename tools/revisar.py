#!/usr/bin/env python3
"""Busca la trampa de GDScript: un elif/else que se pega al if interno de la linea anterior."""
import re,glob,os,sys
H=os.path.dirname(os.path.abspath(__file__))+'/../';bad=0
OK=[l.strip() for l in open(H+'tools/revisar_ok.txt')] if os.path.exists(H+'tools/revisar_ok.txt') else []
for f in sorted(glob.glob(H+'scripts/*.gd')+glob.glob(H+'tests/*.gd')):
    L=open(f).read().split('\n')
    for i,a in enumerate(L[:-1]):
        j=i+1
        while j<len(L) and not L[j].strip(): j+=1
        if j>=len(L): break
        t=lambda s:len(s)-len(s.lstrip('\t'))
        if t(L[j])==t(a) and re.match(r'(elif|else)\b',L[j].strip()):
            b=re.sub(r'"[^"]*"','""',a.strip());n=len(re.findall(r'(?:^|[;:]\s*)(?:if|for|while)\b',b))
            if n>(1 if re.match(r'if\b',b) else 0) and a.strip()[:60] not in OK: bad+=1;print(f'{os.path.basename(f)}:{i+1}: {a.strip()[:110]}  ->  {L[j].strip()[:40]}')
print('trampas:',bad);sys.exit(bad>0)
