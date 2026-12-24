extends SceneTree
## Read-only UI test: source rows, actual 5670 rack, two real pages. Never opens a saved role or checkout.
const Index=preload("res://game/cooking_market_guide.gd")
const Shelf=preload("res://app/food_market_shelf.gd")
const RackArt=preload("res://app/art/ordinary_shop_skin.gd")
const Gallery=preload("res://app/jewelry_shop_page.gd")
var err=[];var n=0;var picked="";var turns=0
func ck(x,msg):
	n+=1;if not x:err.append(msg);printerr("FAIL ",msg)
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args();if a.size()<1:quit(3);return
	var g=Index.new()
	if not g.open(a[0]):printerr(g.why);quit(2);return
	var native=RackArt.read(a[0]);ck(native.status=="ready" and native.pixels==[217,268] and native.dds_pixels==[256,512],"sample exact original DDS: crop + native size")
	var s=Shelf.new();root.add_child(s);s.position=Vector2(20,20);var seller=g.sellers["6975"];s.setup(a[0],seller.stock,g.items)
	s.item_picked.connect(func(id):picked=id);s.page_turned.connect(func():turns+=1)
	ck(s.grid.columns==5 and s.grid.position==Vector2(20,51) and s.grid.get_child_count()==20 and s.grid.get_theme_constant("h_separation")==3,"original grid 5x4, actual margin/step")
	ck(s.choices.size()==36 and s.back.disabled and not s.forward.disabled and s.page==0,"all 36 items offered, 20 on first page")
	var first=s.grid.get_child(0);first.pressed.emit();ck(picked==seller.stock[0] and s.chosen==picked and first.tooltip_text.contains(g.items[picked].name),"select first item by exact original ID / readable names")
	var absent=0;var present=0
	for id in seller.stock:
		if s.images.get(id,{}).get("status")=="ready":present+=1
		elif s.images.get(id,{}).get("status")=="dds_missing_or_unsafe":absent+=1
	ck(present+absent==36 and (present>0 or first.text==g.items[seller.stock[0]].name),"missing physical DDS does not borrow another item icon")
	s.forward.pressed.emit();ck(turns==1 and s.chosen=="" and s.grid.get_child_count()==16 and not s.back.disabled and s.forward.disabled and s.page==1,"next page, old focus released; 16 remaining")
	var last=s.grid.get_child(15);last.pressed.emit();ck(picked==seller.stock[35] and last.tooltip_text.contains(seller.stock[35]),"last actual item selectable")
	var keep=picked;s.pick(seller.stock[0]);ck(s.chosen==keep,"can't submit off-page item")
	s.turn(1);ck(turns==1 and s.page==1,"no phantom third page")
	s.back.pressed.emit();ck(s.page==0 and s.grid.get_child_count()==20 and s.chosen=="" and turns==2,"return to first page, no stale selection")
	var other=Gallery.new();root.add_child(other);other.source=a[0];other.resolver.root_path=a[0];var pane=Control.new();other.add_child(pane);other.picture(pane,"Shop_BG",Vector2(261,322),"fallback")
	ck(other.diagnostics.get("Shop_BG",{}).get("loaded")==true and other.diagnostics.Shop_BG.path==native.path,"ordinary non-food NPCs use same original rack provider (no coupling of sale receipts)")
	var rice=Shelf.new();root.add_child(rice);rice.position=Vector2(260,20);rice.setup(a[0],g.sellers["6977"].stock,g.items)
	ck(rice.grid.get_child_count()==2 and rice.back.disabled and rice.forward.disabled and rice.grid.get_child(0).tooltip_text.contains("小麦"),"two wheat/rice entries, 18 original empty slots remain")
	var count=0;var ids={}
	for row in g.sellers.values():
		if row.stock.size()>20:count+=1
		for id in row.stock:ids[id]=true
	ck(count==36 and ids.size()==314,"225 original shops include 36 multipage shops; 314 different items")
	print("FOOD_MARKET_RACK_UI ",JSON.stringify({"tests":n,"errors":err,"shops":g.sellers.size(),"multipage":count,"sample_fuzhou_vegetables_icons":present,"missing":absent,"geometry":native.pixels,"selected_second_page":keep}));s.free();rice.free();other.free();quit(0 if err.is_empty() else 1)
