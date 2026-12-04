#!/usr/bin/env python3
"""Forwarding audit: inside every NAME_with implementation (and every function that takes
?requested_optimization), each call to a value that has a _with sibling, or to compile_from_cps,
must use the sibling and pass the request.
usage: audit_request_forwarding.py [--table] ; exit 1 if any 'no' remains outside EXCEPTIONS.
Out of scope by design: src/cabol.ml, src/batch_compile.ml, src/lsp (CABOL has its own -O and its command line is unchanged)."""
import re,glob,os,sys
root=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
dirs=['backend','pascard','adabasic','karda','cardalog']
# (file,callee) pairs that legitimately must not forward, with the reason
EXCEPTIONS={
 # alias definition, not a call
 ('src/backend/residual_list_rec.ml','compile_sum_with'): 'pure alias definition compile_recursive_fold_with = compile_sum_with; no call, the request is a parameter of compile_sum_with',
 # local closure named like the top-level compile: it is the closure that already forwards the request
 # smoke entry points: public hand-CPS test fixtures, not compile routes of any CLI
 ('src/adabasic/smoke.ml','Compile.compile_from_cps'): 'compile_smoke is the hand-built smoke program, not a CLI compile route; its public type is pinned',
 ('src/cardalog/smoke.ml','Compile.compile_from_cps'): 'compile_smoke is the hand-built smoke program, not a CLI compile route; its public type is pinned',
 ('src/karda/smoke.ml','Compile.compile_from_cps'): 'compile_smoke is the hand-built smoke program, not a CLI compile route; its public type is pinned',
 ('src/cardalog/surface.ml','compile'): 'local closure `let compile () = ...` (shadows the top-level value); it forwards the request to Residual_sc_surface.try_compile_with',
}
def strip(s):
    out=[];i=0;n=len(s);d=0;instr=False
    while i<n:
        c=s[i]
        if d==0 and not instr and c=='"': instr=True;out.append(c);i+=1;continue
        if instr:
            if c=='\\': out.append('  ');i+=2;continue
            if c=='"': instr=False;out.append(c)
            else: out.append(' ' if c!='\n' else '\n')
            i+=1;continue
        if s.startswith('(*',i): d+=1;out.append('  ');i+=2;continue
        if d>0 and s.startswith('*)',i): d-=1;out.append('  ');i+=2;continue
        if d>0: out.append('\n' if c=='\n' else ' ');i+=1;continue
        if c=="'" and i+2<n and s[i+2]=="'": out.append("   ");i+=3;continue
        out.append(c);i+=1
    return ''.join(out)
files={}
for d in dirs:
    for f in sorted(glob.glob(f'{root}/src/{d}/*.ml')):
        if f.endswith('_main.ml'): continue
        raw=open(f).read(); files[f]=(raw,strip(raw))
defre=re.compile(r"^(?:let rec|let|and)\s+(?:rec\s+)?([a-z_][\w']*)",re.M)
# siblings: module -> names with NAME_with defined (ml) or declared in mli
def header(code,start):
    depth=0;i=start;n=len(code)
    while i<n:
        c=code[i]
        if c in '([{': depth+=1
        elif c in ')]}': depth-=1
        elif c=='=' and depth==0 and code[i+1:i+2] not in ('=','>') and code[i-1] not in '<>=!:|': return code[start:i]
        i+=1
    return code[start:start+300]
sib={}
for f,(raw,code) in files.items():
    mod=os.path.basename(f)[:-3].capitalize()
    for m in defre.finditer(code):
        n=m.group(1)
        hdr=header(code,m.end())
        if n.endswith('_with') and len(n)>5 and 'requested_optimization' in hdr: sib.setdefault(mod,set()).add(n[:-5])
allnames=set().union(*sib.values())
aliases={}
for f,(raw,code) in files.items():
    for m in re.finditer(r'module\s+(\w+)\s*=\s*(?:\w+\.)*(\w+)\b',code):
        aliases.setdefault(f,{})[m.group(1)]=m.group(2)
rows=[];bad=0
for f,(raw,code) in files.items():
    mod=os.path.basename(f)[:-3].capitalize()
    ms=list(defre.finditer(code))
    bounds=[m.start() for m in re.finditer(r'^(?:let|and|module|type|exception|open|include|external)\b',code,re.M)]+[len(code)]
    for m in ms:
        name=m.group(1)
        nxt=min(b for b in bounds if b>m.start())
        body=code[m.end():nxt]
        carries = name.endswith('_with') or '?requested_optimization' in body or '~requested_optimization' in body
        line0=code[:m.end()].count('\n')+1
        def report(pos,callee,ok,why=''):
            global bad
            ln=line0+body[:pos].count('\n')
            key=(os.path.relpath(f,root),callee)
            exc=EXCEPTIONS.get(key)
            rows.append((os.path.relpath(f,root),ln,name,callee,'yes' if ok else ('exception: '+exc if exc else 'NO '+why)))
            if not ok and not exc: bad+=1
        for c in re.finditer(r"(?<![\w'])((?:[A-Z]\w*\.)*)(compile_from_cps)(?![\w'])",body):
            args=body[c.end():c.end()+120]
            report(c.start(),c.group(0),'requested_optimization' in args.split('\n\n')[0][:120],'')
        for c in (re.finditer(r"(?<![\w'])((?:[A-Z]\w*\.)*)([a-z_][\w']*)(?![\w'])",body) if carries else []):
            q,nm=c.group(1),c.group(2)
            base=nm[:-5] if nm.endswith('_with') else nm
            qual=q[:-1].split('.')[-1] if q else None
            # does a sibling exist for (qualifier or this module, base)?
            if q:
                tgt=aliases.get(f,{}).get(qual,qual)
                if base not in sib.get(tgt,set()): continue
            else:
                if base not in sib.get(mod,set()): continue
                if base==name[:-5] and nm==name: continue
            pre=body[max(0,c.start()-8):c.start()]
            if re.search(r"(let|and|rec|val)\s+$",pre): continue
            if nm.endswith('_with'):
                args=body[c.end():c.end()+160]
                ok='requested_optimization' in args
                report(c.start(),c.group(0),ok,'sibling called without the request')
            else:
                after=body[c.end():c.end()+3]
                if after.lstrip().startswith((':','=')) and not after.lstrip().startswith('=='): continue
                report(c.start(),c.group(0),False,'old value used (has a _with sibling)')
tab=sorted(set(rows))
if '--table' in sys.argv:
    for r in tab: print(' | '.join(map(str,r)))
yes=sum(1 for r in tab if r[4]=='yes');no=sum(1 for r in tab if r[4].startswith('NO'));ex=sum(1 for r in tab if r[4].startswith('exception'))
print(f'calls checked {len(tab)}: forwards yes {yes}, NO {no}, exceptions {ex}')
sys.exit(1 if no else 0)
