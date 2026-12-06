extends RefCounted

const FORMS:={
	"cyclone":["逆涡风眼","在身边卷起追随你移动的龙卷风，把周围追兵吸向中心、抛到空中。","W",78.0],
	"serpent":["巡渠水蛟","水蛟自行追猎附近目标，沿途撞开追兵。开镜时它会优先扑向准星中的敌人。","P",72.0],
	"bell":["深井潜钟","三口潜钟依次落向最密的敌群，砸落时震碎冰壳并打断普通敌人。","I",70.0],
	"rails":["双极电枢","两枚电枢绕身旋转，横穿身体的电弧反复切开两侧敌群。移动可以拖动整条电弧。","L",68.0],
	"furnace":["背炉暴走","背炉随身喷出旋转火浪。贴近敌群持续灼烧，每次换水都会激起一次轰爆。","F",76.0]
}
const PARTS:={
	"reverb":["余震阀","R 结束时在最后作用的位置再爆发一次。已中毒或在燃烧的敌人受到额外伤害。","F"],
	"coupling":["泄压联轴","使用 X 缩短 R 的冷却。水箱用掉一半后主动完成换水，也能缩短冷却。","R"],
	"intake":["扩径叶轮","R 的攻击范围变大，持续更久。使用期间吸回周围的经验。","G"]
}
var form:=""
var part:=""
var ready_at:=0.0
var queue:=0

static func data(id:String) -> Array:
	var k:=id.trim_prefix("boss_")
	return FORMS.get(k,PARTS.get(k,[]))
func hand(rng:RandomNumberGenerator) -> Array:
	var pool:Array=FORMS.keys() if form=="" else PARTS.keys()
	var cards:Array=[]
	while cards.size()<3:
		var id:String=pool.pop_at(rng.randi_range(0,pool.size()-1))
		var row:=data(id)
		cards.append({"id":"boss_"+id,"title":row[0],"desc":row[1],"tier":"R · 首领遗物" if form=="" else "R · "+str(FORMS[form][0]),"route_id":row[2],"requires":"立即可用，冷却 %d 秒"%int(row[3]) if form=="" else "改装已获得的 R"})
	return cards
func choose(id:String) -> void:
	var k:=id.trim_prefix("boss_")
	if FORMS.has(k): form=k
	elif PARTS.has(k): part=k
	queue=maxi(0,queue-1)
