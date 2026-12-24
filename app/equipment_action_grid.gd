extends GridContainer
## The prior flowing toolbar could compute a row height after its enclosing
## VBox had already laid out the equipment scroll area. A real right-click
## on the optional wrist strip then hit an overlapping smith shortcut.
## GridContainer gives its parent the full reserved row height deterministically.
var pending_fit=false
func _ready():
	name="EquipmentActions";columns=4;size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if get_parent() is Control:get_parent().resized.connect(request_fit)
func request_fit():
	if pending_fit or not is_inside_tree():return
	pending_fit=true;fit_now.call_deferred()
func fit_now():
	pending_fit=false
	if not is_inside_tree() or not get_parent() is Control:return
	var widest=1.0
	for c in get_children():
		if c is Control and c.visible:
			widest=maxf(widest,c.get_combined_minimum_size().x)
	var available=minf(get_parent().size.x-(18. if get_parent() is ScrollContainer else 0.),maxf(1.,get_viewport_rect().size.x-24.))
	if available<=1:return
	var gap=maxi(0,get_theme_constant("h_separation"));var count=clampi(floori((available+gap)/(widest+gap)),1,6)
	if columns!=count:columns=count
	if get_parent() is ScrollContainer:
		var cap=clampf(get_viewport_rect().size.y*.26,95.,176.)
		var height=clampf(get_combined_minimum_size().y+5.,36.,cap)
		if absf(get_parent().custom_minimum_size.y-height)>1.:
			get_parent().custom_minimum_size.y=height
