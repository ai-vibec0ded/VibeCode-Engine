package backend;

import haxe.Json;

// One keyframe of one layer. x/y is where the layer's pivot sits.
typedef PartKey = {f:Int, part:String, x:Float, y:Float, sx:Float, sy:Float, angle:Float, skew:Float, alpha:Float, visible:Bool, tween:Bool};

// px/py is the pivot inside the part, as a fraction of its size (0.5 = middle)
typedef PartLayer = {name:String, px:Float, py:Float, keys:Array<PartKey>};

typedef PartMatrix = {a:Float, b:Float, c:Float, d:Float, tx:Float, ty:Float};

// An animation built from loose parts of a sprite atlas. Layers are drawn first to last.
class PartAnim
{
	public var fps:Float = 24;
	public var length:Int = 24;
	public var layers:Array<PartLayer> = [];

	public function new() {}

	public function duration():Float
		return length / fps;

	public static function copyKey(k:PartKey):PartKey
		return {f: k.f, part: k.part, x: k.x, y: k.y, sx: k.sx, sy: k.sy, angle: k.angle,
			skew: k.skew, alpha: k.alpha, visible: k.visible, tween: k.tween};

	// state of a layer at a frame, or null when it doesn't exist yet
	public static function sample(layer:PartLayer, frame:Float):PartKey
	{
		var from:PartKey = null;
		var to:PartKey = null;
		for (key in layer.keys)
		{
			if(key.f <= frame) from = key;
			else
			{
				to = key;
				break;
			}
		}
		if(from == null) return null;

		var result:PartKey = copyKey(from);
		if(!from.tween || to == null) return result;

		var ratio:Float = (frame - from.f) / (to.f - from.f);
		inline function mix(a:Float, b:Float):Float return a + (b - a) * ratio;
		result.x = mix(from.x, to.x);
		result.y = mix(from.y, to.y);
		result.sx = mix(from.sx, to.sx);
		result.sy = mix(from.sy, to.sy);
		result.angle = from.angle + wrap(to.angle - from.angle) * ratio; // shortest way round
		result.skew = from.skew + wrap(to.skew - from.skew) * ratio;
		result.alpha = mix(from.alpha, to.alpha);
		return result;
	}

	public static function wrap(degrees:Float):Float
	{
		while (degrees > 180) degrees -= 360;
		while (degrees < -180) degrees += 360;
		return degrees;
	}

	public static function setKey(layer:PartLayer, key:PartKey):Void
	{
		removeKey(layer, key.f);
		layer.keys.push(key);
		layer.keys.sort(function(a, b) return a.f - b.f);
	}

	public static function removeKey(layer:PartLayer, frame:Int):Void
	{
		for (key in layer.keys.copy())
			if(key.f == frame) layer.keys.remove(key);
	}

	// part pixels -> animation space, for a part of size w*h
	public static function matrix(key:PartKey, px:Float, py:Float, w:Float, h:Float):PartMatrix
	{
		var r:Float = key.angle * Math.PI / 180;
		var k:Float = (key.angle + key.skew) * Math.PI / 180;
		var a:Float = key.sx * Math.cos(r);
		var b:Float = key.sx * Math.sin(r);
		var c:Float = -key.sy * Math.sin(k);
		var d:Float = key.sy * Math.cos(k);
		return {a: a, b: b, c: c, d: d, tx: key.x - (a * px * w + c * py * h), ty: key.y - (b * px * w + d * py * h)};
	}

	// the reverse of matrix(), with the pivot in the middle of the part
	public static function decompose(m:PartMatrix, part:String, w:Float, h:Float):PartKey
	{
		var sx:Float = Math.sqrt(m.a * m.a + m.b * m.b);
		var sy:Float = Math.sqrt(m.c * m.c + m.d * m.d);
		var angle:Float = Math.atan2(m.b, m.a);
		var other:Float = Math.atan2(-m.c, m.d);
		if(m.a * m.d - m.b * m.c < 0) // mirrored part
		{
			sy = -sy;
			other = Math.atan2(m.c, -m.d);
		}
		return {f: 0, part: part, x: m.tx + (m.a * w + m.c * h) / 2, y: m.ty + (m.b * w + m.d * h) / 2, sx: sx, sy: sy,
			angle: angle * 180 / Math.PI, skew: wrap((other - angle) * 180 / Math.PI), alpha: 1, visible: true, tween: false};
	}

	public function toJson():String
		return Json.stringify({fps: fps, length: length, layers: layers});

	public static function fromJson(raw:String):PartAnim
	{
		var data:Dynamic = Json.parse(raw);
		var anim:PartAnim = new PartAnim();
		anim.fps = data.fps;
		anim.length = data.length;
		anim.layers = cast data.layers;
		return anim;
	}
}
