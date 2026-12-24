"""Cold acceptance: chosen actual individual and exactly three permitted profile changes."""
import copy,json,sys
from pathlib import Path
a,b,log=map(Path,sys.argv[1:]);x,y=[json.loads(p.read_text())["profile"] for p in [a,b]]
r=json.loads(next(s.split(" ",1)[1] for s in log.read_text().splitlines() if s.startswith("BAG_PET_BOOK_HOST ")));e=r["evidence"];k=e["key"];item=e["book"];t=e["ticket"];who=e["uid"];z=copy.deepcopy(x)
z["inventory"].pop(item);z["local_pet_book_stock_v1"]["tickets"][t]["recipient"]=who;z["pets"][k].setdefault("local_learned_books_v1",{})[item]=t
v=[not r["failed"],x["inventory"][item]==1,x["local_spirit_shop"]["purchase"]["uid"]==t and x["local_spirit_shop"]["purchase"]["price"]==25,x["pets"][k]["birth6"]["uid"]==who,x["pets"][e["peer"]]["birth6"]["uid"]!=who,x["pets"][k]["name"]==x["pets"][e["peer"]]["name"],y["local_spirit_shop"]==x["local_spirit_shop"] and e["spirit"]==597,y["wins"]==x["wins"]==27,y==z]
print("BAG_PET_BOOK_COLD",sum(v),"/",len(v),"exact permitted profile changes",v[-1]);sys.exit(not all(v))
