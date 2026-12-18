extends Node3D
## Paper is wrapped around a mechanical drum, not fixed to the pen. Both
## traces are illustrative. Local movement neither advances nor resets story.
var speed:=0.011
var spindle:MeshInstance3D
func configure(radius:float,height:float,phase:float,rate:float)->void:
	speed=rate
	var drum:=CylinderMesh.new();drum.top_radius=radius;drum.bottom_radius=radius;drum.height=height
	drum.radial_segments=40;drum.rings=1;drum.cap_top=false;drum.cap_bottom=false
	var paper:=StandardMaterial3D.new();paper.albedo_texture=preload("res://landmark/art/drum.png")
	paper.roughness=.84;paper.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	drum.material=paper;spindle=MeshInstance3D.new();spindle.mesh=drum;spindle.rotation.y=phase;add_child(spindle)
func _process(dt:float)->void:
	spindle.rotate_y(dt*speed)
