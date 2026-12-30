#!/usr/bin/env python3
"""GDScript lets a block begin on the line of its header only if it also ends there. This opens such lines up when more follows below. usage: unfold.py files"""
import sys,re
def cut(s):
    d=0;q=None;i=0
    while i<len(s):
        c=s[i]
        if q: 
            if c=='\\': i+=1
            elif c==q: q=None
        elif c in '"\'': q=c
        elif c=='#': return None
        elif c in '([{': d+=1
        elif c in ')]}': d-=1
        elif c==':' and d==0 and s[i+1:i+2]!='=':
            r=s[i+1:].strip()
            if re.match(r'(static )?func\b',s) or re.match(r'(for|if|elif|else|while)\b',s):
                if s.startswith('for') and ' in ' not in s[:i]: i+=1; continue
                return (s[:i+1],r) if r and not r.startswith('#') else None
        i+=1
def parts(s):
    """top-level statements of a line"""
    o=[];d=0;q=None;a=0;i=0
    while i<len(s):
        c=s[i]
        if q:
            if c=='\\': i+=1
            elif c==q: q=None
        elif c in '"\'': q=c
        elif c in '([{': d+=1
        elif c in ')]}': d-=1
        elif c==';' and d==0: o.append(s[a:i]); a=i+1
        i+=1
    return o+[s[a:]]
H=re.compile(r'(for|if|elif|else|while)\b')
def ind(l): return len(l)-len(l.lstrip('\t'))
def go(L):
    for i,l in enumerate(L):
        if not l.strip() or l.lstrip().startswith('#'): continue
        n=ind(l); j=i+1
        while j<len(L) and not L[j].strip(): j+=1
        if j>=len(L) or ind(L[j])<=n: continue
        s=l.strip(); c=cut(s)
        if c is None:
            if re.match(r'(static )?(func|class|enum)\b',s) or H.match(s) or not cut(' '.join(['if x:',s])): 
                if H.match(s) or re.match(r'(static )?(func|class|enum)\b',s): continue
            p=parts(s)
            for k in range(1,len(p)):
                if H.match(p[k].strip()): return L[:i]+['\t'*n+';'.join(p[:k]).strip(),'\t'*n+';'.join(p[k:]).strip()]+L[i+1:]
            continue
        h,r=c
        if H.match(r) and r.endswith(':') and cut(r) is None: continue      # two headers on one line are fine
        if r.endswith(':'):
            e=j
            while e<len(L) and (not L[e].strip() or ind(L[e])>n): e+=1
            return L[:i]+['\t'*n+h,'\t'*(n+1)+r]+['\t'+x if x.strip() else x for x in L[i+1:e]]+L[e:]
        return L[:i]+['\t'*n+h,'\t'*(n+1)+r]+L[i+1:]
    return None
for f in sys.argv[1:]:
    L=open(f).read().split('\n'); ch=0
    while (M:=go(L)) and ch<900: L=M; ch+=1
    if ch: open(f,'w').write('\n'.join(L)); print('opened',ch,'lines in',f)
