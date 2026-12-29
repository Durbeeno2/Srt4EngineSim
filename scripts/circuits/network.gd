## Sparse nodal analysis. Every branch is a conductance in parallel with an
## optional current source, so the matrix stays symmetric. Elimination order
## and fill are planned once per topology. A change of value only repeats
## the arithmetic, which is short because a wiring loom is nearly a tree.
extends RefCounted

const LEAK := 1e-10 # Insulation, 10 gigohms from each node to the reference.

var names:=PackedStringArray()
var index:={}
var g:=PackedFloat64Array()
var source:=PackedFloat64Array() # Amps driven from b to a inside a branch.
var volts:=PackedFloat64Array()
var _a:=PackedInt32Array()
var _b:=PackedInt32Array()
var _planned:=false
var _order:=PackedInt32Array()
var _start:=PackedInt32Array()
var _next:=PackedInt32Array() # Neighbors left when a pivot is removed.
var _pivot_slot:=PackedInt32Array() # Off-diagonal slot of each such pair.
var _targets:=PackedInt32Array() # Slot updated by each pair of neighbors.
var _edge:=PackedInt32Array() # Branch to off-diagonal slot.
var _slots:=0
var _diag:=PackedFloat64Array()
var _off:=PackedFloat64Array()


func node(id:String) -> int:
	if index.has(id): return index[id]
	var at:=names.size()
	index[id]=at
	names.append(id)
	_planned=false
	return at


## The reference is node "0" and is not part of the matrix.
func branch(a:String,b:String,conductance:=0.) -> int:
	_a.append(-1 if a=="0" else node(a))
	_b.append(-1 if b=="0" else node(b))
	g.append(conductance)
	source.append(0.)
	_planned=false
	return g.size()-1


## Forget branches added after a mark, such as leads and faults.
func truncate(count:int) -> void:
	if count>=g.size(): return
	_a.resize(count)
	_b.resize(count)
	g.resize(count)
	source.resize(count)
	_planned=false


static func _key(i:int,j:int) -> int:
	return mini(i,j)*65536+maxi(i,j)


## Minimum degree order. Buckets keep the search short.
func _plan() -> void:
	var n:=names.size()
	var near:=[]
	for i in n: near.append({})
	for e in g.size():
		var i:=_a[e]
		var j:=_b[e]
		if i>=0 and j>=0 and i!=j:
			near[i][j]=true
			near[j][i]=true
	var slot:={}
	_order.clear()
	_start=PackedInt32Array([0])
	_next.clear()
	_pivot_slot.clear()
	_targets.clear()
	var buckets:=[]
	for i in n:
		var size:int=near[i].size()
		while buckets.size()<=size: buckets.append({})
		buckets[size][i]=true
	while _order.size()<n:
		var low:=0
		while buckets[low].is_empty(): low+=1
		var pivot:int=buckets[low].keys()[0]
		buckets[low].erase(pivot)
		_order.append(pivot)
		var ring:Array=near[pivot].keys()
		for i:int in ring:
			var k:=_key(pivot,i)
			if not slot.has(k): slot[k]=slot.size()
			_next.append(i)
			_pivot_slot.append(slot[k])
			buckets[near[i].size()].erase(i)
			near[i].erase(pivot)
		for u in ring.size():
			for v in range(u+1,ring.size()):
				var k:=_key(ring[u],ring[v])
				if not slot.has(k): slot[k]=slot.size()
				_targets.append(slot[k])
				near[ring[u]][ring[v]]=true
				near[ring[v]][ring[u]]=true
		for i:int in ring:
			var size:int=near[i].size()
			while buckets.size()<=size: buckets.append({})
			buckets[size][i]=true
		_start.append(_next.size())
	_edge.resize(g.size())
	for e in g.size():
		_edge[e]=slot[_key(_a[e],_b[e])] if _a[e]>=0 and _b[e]>=0 and _a[e]!=_b[e] else -1
	_slots=slot.size()
	_planned=true


func factor() -> void:
	if not _planned: _plan()
	var n:=names.size()
	_diag.resize(n)
	_diag.fill(LEAK)
	_off.resize(_slots)
	_off.fill(0.)
	for e in g.size():
		var y:=g[e]
		if y==0.: continue
		var i:=_a[e]
		var j:=_b[e]
		if i==j: continue
		if i>=0: _diag[i]+=y
		if j>=0: _diag[j]+=y
		if _edge[e]>=0: _off[_edge[e]]-=y
	var t:=0
	for step in n:
		var d:=_diag[_order[step]]
		var from:=_start[step]
		var to:=_start[step+1]
		for u in range(from,to):
			var y:=_off[_pivot_slot[u]]
			var l:=y/d
			_diag[_next[u]]-=l*y
			for v in range(u+1,to):
				_off[_targets[t]]-=l*_off[_pivot_slot[v]]
				t+=1
		for u in range(from,to): _off[_pivot_slot[u]]/=d


## Node voltages for a vector of injected amps.
func back(rhs:PackedFloat64Array) -> PackedFloat64Array:
	var x:=rhs.duplicate()
	var n:=_order.size()
	for step in n:
		var y:=x[_order[step]]
		if y==0.: continue
		for u in range(_start[step],_start[step+1]): x[_next[u]]-=_off[_pivot_slot[u]]*y
	for step in range(n-1,-1,-1):
		var p:=_order[step]
		var y:=x[p]/_diag[p]
		for u in range(_start[step],_start[step+1]): y-=_off[_pivot_slot[u]]*x[_next[u]]
		x[p]=y
	return x


func solve() -> void:
	factor()
	var rhs:=PackedFloat64Array()
	rhs.resize(names.size())
	for e in g.size():
		var i:=source[e]
		if i==0.: continue
		if _a[e]>=0: rhs[_a[e]]+=i
		if _b[e]>=0: rhs[_b[e]]-=i
	volts=back(rhs)


## Response of every node to one amp pushed in at a and out at b.
func transfer(a:String,b:String) -> PackedFloat64Array:
	var rhs:=PackedFloat64Array()
	rhs.resize(names.size())
	if a!="0": rhs[index[a]]+=1.
	if b!="0": rhs[index[b]]-=1.
	return back(rhs)


func at(id:String) -> float:
	if id=="0": return 0.
	return volts[index[id]] if index.has(id) and index[id]<volts.size() else 0.


func ends(e:int) -> PackedInt32Array:
	return PackedInt32Array([_a[e],_b[e]])


## A rebuilt network has no voltages before it is solved.
func drop(e:int) -> float:
	if _a[e]>=volts.size() or _b[e]>=volts.size(): return 0.
	return (volts[_a[e]] if _a[e]>=0 else 0.)-(volts[_b[e]] if _b[e]>=0 else 0.)


## Amps flowing through a branch from a to b.
func amps(e:int) -> float:
	return g[e]*drop(e)-source[e]


## Hold a branch near a voltage behind its own resistance.
func supply(e:int,value:float,conductance:float) -> void:
	g[e]=conductance
	source[e]=value*conductance
