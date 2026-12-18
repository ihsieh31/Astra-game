extends SceneTree
## Measure the real mounted window components and open horn. Rear collision
## ownership is tested separately against the complete district signature.
var failed:Array[String]=[]
func _initialize()->void:call_deferred("_run")
func _assert(x:bool,msg:String)->void:
	if not x:failed.append(msg)
func _run()->void:
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	await physics_frame
	var shop:=current_scene.find_child("SouthBaySound",true,false) as Node3D
	if not shop:printerr("No mounted record store");quit(1);return
	var fit:=shop.get_node("RecordAndRepairFixtures") as MeshInstance3D
	var pane:=shop.get_node("SeatedShopfrontGlazing") as MeshInstance3D
	var box:=fit.mesh.get_aabb().merge(pane.mesh.get_aabb())
	_assert(shop.get_child_count()==2 and fit.mesh.get_surface_count()==1 and pane.mesh.get_surface_count()==1,"two surfaces, no new light, collision or interaction")
	_assert(shop.position.distance_to(Vector3(-8.39,0,-50.))<.0001 and box.position.x>=-1.04 and box.end.x<.145 and box.position.y>=.420 and box.end.y<2.51 and absf(box.position.z)<3.89 and absf(box.end.z)<3.89,"entire visual footprint stays within original storefront/roof")
	var counts:Array[int]=[]
	var reversed:=0;var mask:={}
	for m:MeshInstance3D in [fit,pane]:
		var a:=m.mesh.surface_get_arrays(0)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX];var uv2:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
		for i in range(0,idx.size(),3):
			var x:=idx[i];var y:=idx[i+1];var z:=idx[i+2]
			mask[roundi(uv2[x].x)]=true
			if not v[x].is_finite() or not n[x].is_finite() or (v[y]-v[x]).cross(v[z]-v[x]).dot(n[x]+n[y]+n[z])>.00000010:reversed+=1
		counts.append(idx.size()/3)
	var far:Array=fit.mesh.get("_surfaces")[0].get("lods",[])
	var far_count:int=far[1].size()/6 if far.size()==2 else 0
	_assert(reversed==0 and counts[0]<6750 and counts[1]==84 and far_count<counts[0]*.68 and far_count>1000 and mask.size()==13,"finite mesh with thirteen finishes, seven panes and genuine cheaper scene LOD")
	var z2:=.5*(10.19*.76*.25)
	var a0:=Vector3(.34,1.71,z2)
	var a1:=Vector3(-1.037,1.71,z2)
	var front:=_hits(pane.mesh,a0,a1)
	var behind:=_hits(fit.mesh,a0,a1)
	_assert(front.size()==2 and absf(front[0]-front[1]-.004)<.0002,"transparent material sits on a four-millimetre solid")
	_assert(not behind.is_empty() and not front.is_empty() and front[0]-behind[0]>.80,"sightline crosses glass into a deep room, not emissive card")
	var axis:=Vector3(.48,.057,.875).normalized()
	var bell:=Vector3(-.524,1.253,3.*z2-.04)+Vector3(.109,-.051,.018)
	var edge:=Vector3.UP.slide(axis).normalized()*.089
	var mouth:=bell+axis*.253
	_assert(_hits(fit.mesh,mouth+axis*.10,mouth-axis*.176,4).is_empty() and not _hits(fit.mesh,mouth+edge+axis*.10,mouth+edge-axis*.053,4).is_empty(),"coiled display horn has an actual hollow mouth and actual rim")
	var sound_z:=-3.*z2+.404
	var cone:=_hits(fit.mesh,Vector3(.31,1.121,sound_z),Vector3(-.601,1.121,sound_z))
	var baffle:=_hits(fit.mesh,Vector3(.31,1.116,sound_z+.161),Vector3(-.601,1.116,sound_z+.161))
	_assert(not cone.is_empty() and not baffle.is_empty() and baffle[0]-cone[0]>.008,"speaker face really has an aperture, exposing the recessed cone")
	var label:=current_scene.find_child("SouthBaySoundTitle",true,false) as Label3D
	_assert(label!=null and label.text=="南灣樂局" and label.font.has_char("樂".unicode_at(0)),"real traditional 樂 glyph rather than missing-glyph square")
	print("MUSIC_GEOMETRY bounds=",box," triangles=",counts," far_opaque=",far_count," pane=",front," back=",behind," speaker=",cone," relative to ",baffle," failures=",failed)
	quit(0 if failed.is_empty() else 1)
func _hits(m:Mesh,a:Vector3,b:Vector3,family:int=-1)->Array[float]:
	var d:=[]
	var data:=m.surface_get_arrays(0)
	var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var ix:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var marks:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	for i in range(0,ix.size(),3):
		if family>=0 and roundi(marks[ix[i]].x)!=family:continue
		var hit=Geometry3D.segment_intersects_triangle(a*100.,b*100.,v[ix[i]]*100.,v[ix[i+1]]*100.,v[ix[i+2]]*100.)
		if hit==null:continue
		var x:float=Vector3(hit).x*.01
		var dup:=false
		for value in d:
			if absf(x-float(value))<.00002:dup=true
		if not dup:d.append(x)
	d.sort()
	d.reverse()
	var vals:Array[float]=[]
	vals.assign(d)
	return vals
