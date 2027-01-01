package backend;

import backend.PartAnim;

private typedef Leaf = {id:String, part:String, m:PartMatrix};

// Reads the compact Animation.json written by Adobe Animate exporters (AN / SD / SI / ASI)
// and flattens its nested symbols into one layer per visible part.
class AnimateImport
{
	var symbols:Map<String, Dynamic> = new Map(); // name -> timeline
	var lengths:Map<String, Int> = new Map();
	var main:Dynamic;
	public var fps:Float = 24;

	public function new(data:Dynamic)
	{
		if(data.AN == null) throw 'This Animation.json format is not supported yet';
		main = data.AN.TL;
		if(data.MD != null && data.MD.FRT != null) fps = data.MD.FRT;
		if(data.SD != null)
		{
			var list:Array<Dynamic> = cast data.SD.S;
			for (symbol in list) symbols.set(symbol.SN, symbol.TL);
		}
	}

	// what can be imported: "animations/..." symbols first, then the whole stage, then the rest
	public function choices():Array<String>
	{
		var first:Array<String> = [];
		var rest:Array<String> = [];
		for (name in symbols.keys())
			(name.startsWith('animations/') ? first : rest).push(name);
		first.sort(Reflect.compare);
		rest.sort(Reflect.compare);
		first.push('(main timeline)');
		return first.concat(rest);
	}

	// sizes: part name -> [width, height]
	public function build(symbol:String, sizes:Map<String, Array<Float>>):PartAnim
	{
		var timeline:Dynamic = symbols.exists(symbol) ? symbols.get(symbol) : main;
		var anim:PartAnim = new PartAnim();
		anim.fps = fps;
		anim.length = timelineLength(timeline);

		var order:Array<String> = [];
		var layers:Map<String, PartLayer> = new Map();
		var minX:Float = 1e9;
		var minY:Float = 1e9;
		var maxX:Float = -1e9;
		var maxY:Float = -1e9;

		for (frame in 0...anim.length)
		{
			var leaves:Array<Leaf> = [];
			collect(timeline, frame, {a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0}, symbol, leaves, 0);

			var seen:Map<String, Bool> = new Map();
			var previous:Int = -1;
			for (leaf in leaves)
			{
				var size:Array<Float> = sizes.get(leaf.part);
				if(size == null) continue;

				// use a second layer when the existing one would draw this part in the wrong order
				var id:String = leaf.id;
				var copy:Int = 0;
				while (layers.exists(id) && order.indexOf(id) <= previous) id = '${leaf.id}#${++copy}';

				var layer:PartLayer = layers.get(id);
				if(layer == null)
				{
					layer = {name: 'part ${leaf.part}', px: 0.5, py: 0.5, keys: []};
					layers.set(id, layer);
					order.insert(previous + 1, id);
				}
				previous = order.indexOf(id);
				seen.set(id, true);

				var key:PartKey = PartAnim.decompose(leaf.m, leaf.part, size[0], size[1]);
				key.f = frame;
				var last:PartKey = layer.keys.length > 0 ? layer.keys[layer.keys.length - 1] : null;
				if(last == null || !same(last, key)) layer.keys.push(key);

				minX = Math.min(minX, key.x);
				minY = Math.min(minY, key.y);
				maxX = Math.max(maxX, key.x);
				maxY = Math.max(maxY, key.y);
			}

			for (id => layer in layers)
			{
				if(seen.exists(id)) continue;
				var last:PartKey = layer.keys[layer.keys.length - 1];
				if(!last.visible) continue;
				var hidden:PartKey = PartAnim.copyKey(last);
				hidden.f = frame;
				hidden.visible = false;
				layer.keys.push(hidden);
			}
		}

		// center the result on 0,0
		for (id in order)
		{
			var layer:PartLayer = layers.get(id);
			for (key in layer.keys)
			{
				key.x -= (minX + maxX) / 2;
				key.y -= (minY + maxY) / 2;
			}
			anim.layers.push(layer);
		}
		return anim;
	}

	static function same(a:PartKey, b:PartKey):Bool
		return a.visible && a.part == b.part && Math.abs(a.x - b.x) < 0.01 && Math.abs(a.y - b.y) < 0.01
			&& Math.abs(a.sx - b.sx) < 0.0005 && Math.abs(a.sy - b.sy) < 0.0005
			&& Math.abs(a.angle - b.angle) < 0.01 && Math.abs(a.skew - b.skew) < 0.01;

	function timelineLength(timeline:Dynamic):Int
	{
		var result:Int = 1;
		var layers:Array<Dynamic> = cast timeline.L;
		for (layer in layers)
		{
			var frames:Array<Dynamic> = cast layer.FR;
			for (frame in frames)
				result = Std.int(Math.max(result, frame.I + frame.DU));
		}
		return result;
	}

	function collect(timeline:Dynamic, frame:Int, parent:PartMatrix, path:String, out:Array<Leaf>, depth:Int):Void
	{
		if(depth > 16) return;

		var layers:Array<Dynamic> = cast timeline.L;
		var l:Int = layers.length;
		while (--l >= 0) // the first layer in the file is the top one
		{
			var frames:Array<Dynamic> = cast layers[l].FR;
			for (keyframe in frames)
			{
				var start:Int = keyframe.I;
				var length:Int = keyframe.DU;
				if(frame < start || frame >= start + length) continue;

				var elements:Array<Dynamic> = cast keyframe.E;
				for (i in 0...elements.length)
				{
					var id:String = '$path/$l.$i';
					var sprite:Dynamic = elements[i].ASI;
					if(sprite != null)
					{
						out.push({id: id, part: Std.string(sprite.N), m: combine(parent, sprite.MX)});
						continue;
					}

					var instance:Dynamic = elements[i].SI;
					if(instance == null) continue;
					var name:String = instance.SN;
					var child:Dynamic = symbols.get(name);
					if(child == null) continue;

					if(!lengths.exists(name)) lengths.set(name, timelineLength(child));
					var total:Int = lengths.get(name);
					var childFrame:Int = instance.FF == null ? 0 : instance.FF;
					if(instance.LP == 'LP') childFrame = (childFrame + frame - start) % total;
					else if(instance.LP == 'PO') childFrame = Std.int(Math.min(childFrame + frame - start, total - 1));

					collect(child, childFrame, combine(parent, instance.MX), '$id:$name', out, depth + 1);
				}
				break;
			}
		}
	}

	static function combine(p:PartMatrix, mx:Array<Float>):PartMatrix
		return {
			a: p.a * mx[0] + p.c * mx[1],
			b: p.b * mx[0] + p.d * mx[1],
			c: p.a * mx[2] + p.c * mx[3],
			d: p.b * mx[2] + p.d * mx[3],
			tx: p.a * mx[4] + p.c * mx[5] + p.tx,
			ty: p.b * mx[4] + p.d * mx[5] + p.ty
		};
}
