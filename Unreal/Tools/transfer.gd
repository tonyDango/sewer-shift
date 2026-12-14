extends SceneTree
# Run with the project's Godot 4.5.1 executable, --headless --path . -s Unreal/Tools/transfer.gd.
const Book=preload("res://water_builds.gd")
const Branches=preload("res://mod_tree.gd")
func _initialize():
	var path="res://Unreal/Bake/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	var art=Image.new()
	assert(art.load_svg_from_string(FileAccess.get_file_as_string("res://ui/wordmark.svg"),1.5)==OK)
	art.save_png(path+"StationLogo.png")
	var sheet=Image.load_from_file("res://ui/stickers.png")
	sheet.convert(Image.FORMAT_RGBA8)
	for y in sheet.get_height():
		for x in sheet.get_width():
			var c=sheet.get_pixel(x,y)
			c.a*=smoothstep(.025,.095,Vector3(c.r-.043,c.g-.098,c.b-.137).length())
			sheet.set_pixel(x,y,c)
	sheet.save_png(path+"StationSeals.png")
	DirAccess.copy_absolute("res://ui/cover.png",path+"StationCover.png")
	var anim=preload("res://wardrobe/entrance.gd")
	var clips=preload("res://wardrobe/entrance_clips.gd").CLIPS
	var poses={}
	for style in clips:
		poses[style]=[]
		for k in clips[style]:
			var row=[k[0],k[2]]
			for v in [k[1],k[3],k[4]]:
				row.append_array([v.x,v.z,v.y])
			for i in [5,6]:
				var v=anim.HAND.get(k[i],Vector4(.31,2.29 if k[i]=="glasses" else 2.37,.211,0))
				row.append_array([v.x,v.z,v.y])
			for i in [7,8]:
				var v=anim.BOOT[k[i]]
				row.append_array([v.x,v.z,v.y])
			poses[style].append(row)
	var motion=FileAccess.open(path+"arrival.json",FileAccess.WRITE)
	motion.store_string(JSON.stringify(poses))
	motion.close()
	var data=[]
	for id in Book.DATA.keys()+Branches.nodes.keys():
		var b=Branches.nodes.get(id,{})
		var n=Book.ROUTES.find(Book.route(id))
		var score=[]
		for i in 3: score.append(Book.draw_score(id,{},i,1.0))
		data.append([id,n,Book.layer(id),Book.title(id),Book.description(id),Book.needs(id),b.get("event",""),b.get("effects",[]),b.get("cost",""),score])
	var file=FileAccess.open(path+"book.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	print("Station library ",data.size())
	quit()
