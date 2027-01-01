import random,json,os
P=os.environ["P"]; rnd=random.Random(7); out=[]
K={"plain":[("ab","ab"),("7","7"),("","")],"qcomma":[('"x, y"',"x, y")],"qbreak":[('"x\ny"',"x\ny"),('"x\r\ny"',"x\r\ny"),('"x\ry, z"',"x\ry, z")],"qq":[('"a ""b"" c"','a "b" c'),('"""a"""','"a"')],"emptyq":[('""',"")],
"sp_q":[(' "x, y"',"x, y"),('  "x\ny"',"x\ny"),(' "a ""b"", c"','a "b", c')],"tab_q":[('\t"x, y"',"x, y")],"q_sp":[('"x, y" ',"x, y")],"inch":[('5" pipe','5" pipe'),('6"','6"')],"inch_pair":[('5" x 6"','5" x 6"'),('a "b" c','a "b" c')],
"bs":[(r'"a\"b"',r'a"b'),(r'"a \"b\" c"','a "b" c')],"bs_comma":[(r'"a\", b"','a", b')],"afterq":[('"ab" cd','?')],"afterq2":[('"ab" "cd"','?')],"afterq3":[('"ab" c"','?')],"cr":[("x\ry","x\ry")],"lead_q":[('" mark','" mark')],"sp_open":[(' "x',' "x')],"nbsp":[("\u00a0a","\u00a0a")]}
odd=[k for k in K if k not in("plain","qcomma","qbreak","qq","emptyq")]; norm=["plain","plain","plain","qcomma","qbreak","qq","emptyq"]
for i in range(24000):
    w=rnd.choice([1,2,3]); n=rnd.randint(1,5); pick=rnd.sample(odd,rnd.choice([0,1,1,1,2])); eol=rnd.choice(["\n","\n","\n","\r\n","\r"]); rows=[]; truth=[]; used=set(pick and [])
    for r in range(n):
        a=[];b=[]
        for c in range(w):
            k=rnd.choice(pick) if pick and rnd.random()<.45 else rnd.choice(norm); x,t=rnd.choice(K[k])
            if k=="cr" and eol!="\n" : x,t="ab","ab"; k="plain"
            used.add(k); a.append(x); b.append(t.strip(" \t\r"))
        trail=rnd.random()
        rows.append(",".join(a)); truth.append(b)
    shape=rnd.choice(["","","","trail","short"]) if w>1 else ""
    if shape=="trail": rows=[r+"," for r in rows]
    if shape=="short": 
        j=rnd.randrange(n); 
        if truth[j][0] and "," not in rows[j].split(",")[0]: rows[j]=rows[j].split(",")[0]; truth[j]=[truth[j][0]]+[""]*(w-1)
        if '"' in rows[j]: shape="";continue
    t=eol.join([",".join("abc"[:w])]+rows)+(eol if rnd.random()<.8 else "")
    out.append(dict(i=len(out),w=w,eol=eol,shape=shape,used=sorted(used),text=t,truth=truth))
os.makedirs(P+"/fz",exist_ok=True)
for o in out: open(f"{P}/fz/{o['i']}.csv","wb").write(o["text"].encode())
json.dump(out,open(P+"/fz.json","w")); print(len(out))
