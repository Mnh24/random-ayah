"""Makes a small file from a book of Quranpedia: 115 offsets, then for each surah an xz piece.
A piece holds blocks: \\x1e first,last,... \\x1f text. A text that belongs to several ayat is kept once."""
import json,gzip,re,sys,struct,lzma,html
def clean(t):
    t=t.replace('\r\n','\n').replace('\r','')
    t=re.sub(r'<br\s*/?>|</p>|</div>|</li>|</h\d>','\n',t); t=re.sub(r'<p[^>]*>|<div[^>]*>|<li[^>]*>','\n',t)
    t=re.sub(r'<span[^>]*book-ayah[^>]*>(.*?)</span>','\x02\\1\x03',t,flags=re.S)
    t=re.sub(r'<(strong|b|h\d)[^>]*>','\x04',t); t=re.sub(r'</(strong|b)>','\x05',t)
    t=re.sub(r'<[^>]+>','',t); t=html.unescape(t).replace('\xa0',' ').replace('\ufeff','')
    t=re.sub(r'\x04\s*','\x04',t); t=re.sub(r'(?m)^\s*ج ?[٠-٩]+ ?، ?ص ?: ?[٠-٩]+\s*$','',t)
    t=re.sub(r'\x04\s*\x05|\x02\s*\x03','',t)
    t=re.sub(r'[ \t]+',' ',t); t=re.sub(r' *\n *','\n',t); t=re.sub(r'\n{2,}','\n',t)
    return t.strip()
def blocks(d):
    out={}
    for a in d['ayahs']:
        t='\n'.join(x for x in (clean(c['text'] or '') for c in a['content']) if x)
        if t: out.setdefault(a['surah'],{}).setdefault(t,[]).append(a['ayah'])
    return out
def write(by,path):
    parts=[]
    for s in range(1,115):
        b=sorted(((sorted(set(v)),t) for t,v in by.get(s,{}).items()),key=lambda x:x[0])
        raw=''.join('\x1e'+','.join(map(str,v))+'\x1f'+t for v,t in b).encode()
        parts.append(lzma.compress(raw,format=lzma.FORMAT_XZ,preset=6|lzma.PRESET_EXTREME) if raw else b'')
    off=460;o=[]
    for p in parts:o.append(off);off+=len(p)
    o.append(off); open(path,'wb').write(struct.pack('<115I',*o)+b''.join(parts)); return off
if __name__=='__main__':
    d=json.load(gzip.open(sys.argv[1]));by=blocks(d)
    n=sum(len(t) for s in by.values() for t in s);k={a for s in by for v in by[s].values() for a in [(s,x) for x in v]}
    print(sys.argv[2],d['book']['name'],'blocks',sum(map(len,by.values())),'chars',n,'ayat',len(k),'bytes',write(by,sys.argv[2]))
