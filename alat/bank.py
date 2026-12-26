import re,json,sys,os
d=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../data');out=[];seen={};bad=0
for l in (1,2,3,4):
  k='';n=0
  for i,b in enumerate(open(f'{d}/{l}.txt',encoding='utf8'),1):
    b=b.strip()
    if not b: continue
    if b[0]=='@': k=b[1:];continue
    j,s=b.split('|');n+=1
    if not re.fullmatch('[A-Z]{3,12}',j): print('BENTUK',l,i,j);bad+=1;continue
    if j in seen: print('GANDA',j,l,seen[j]);bad+=1;continue
    if re.search(r'\b'+j+r'\b',s.upper()): print('BOCOR',j,s);bad+=1
    if len(s)>95: print('PANJANG',j,len(s))
    seen[j]=l;out.append([j,s,k,l])
  print(l,n)
U=[set(re.findall('[A-Z]+',o[1].upper())) for o in out]
ix={o[0]:i for i,o in enumerate(out)}
bocor=[set() for _ in out]
for i,u in enumerate(U):
  for w in u:
    if w in ix and ix[w]!=i: bocor[i].add(ix[w]);bocor[ix[w]].add(i)
for o,b in zip(out,bocor): o.append(sorted(b))
print('pasangan saling membocorkan',sum(map(len,bocor))//2)
json.dump(out,open(f'{d}/bank.json','w',encoding='utf8'),ensure_ascii=False,separators=(',',':'))
print(len(out));sys.exit(bad>0)
