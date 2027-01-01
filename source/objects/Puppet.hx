package objects;

import backend.PartAnim;
import backend.PartLibrary;

// One part drawn with a free affine matrix, so it can rotate, stretch and skew
class PartSprite extends FlxSprite
{
	public var m:PartMatrix = {a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0};
	public var part:Part;

	public function new()
	{
		super();
		antialiasing = ClientPrefs.data.antialiasing;
	}

	public function setPart(value:Part):Void
	{
		if(part == value) return;
		part = value;
		frames = value.frames;
		frame = value.frame;
	}

	// is this world point inside the part's rectangle?
	public function contains(x:Float, y:Float):Bool
	{
		if(part == null || !visible) return false;
		var det:Float = m.a * m.d - m.b * m.c;
		if(Math.abs(det) < 0.0001) return false;
		var dx:Float = x - m.tx;
		var dy:Float = y - m.ty;
		var u:Float = (m.d * dx - m.c * dy) / det;
		var v:Float = (m.a * dy - m.b * dx) / det;
		return u >= 0 && v >= 0 && u <= part.w && v <= part.h;
	}

	override public function draw():Void
	{
		if(part == null || alpha <= 0) return;
		for (camera in cameras)
		{
			if(!camera.visible || !camera.exists) continue;
			var x:Float = m.tx - camera.scroll.x * scrollFactor.x;
			var y:Float = m.ty - camera.scroll.y * scrollFactor.y;
			if(part.rotated) // turn the stored pixels back upright: (u, v) -> (v, h - u)
				_matrix.setTo(-m.c, -m.d, m.a, m.b, x + m.c * part.h, y + m.d * part.h);
			else
				_matrix.setTo(m.a, m.b, m.c, m.d, x, y);
			camera.drawPixels(part.frame, framePixels, _matrix, colorTransform, blend, antialiasing, shader);
		}
	}
}

// Shows one frame of a PartAnim at a position and size
class Puppet extends FlxTypedGroup<PartSprite>
{
	public var library:PartLibrary;
	public var anim:PartAnim;
	public var originX:Float = 0;
	public var originY:Float = 0;
	public var size:Float = 1;

	public function new(library:PartLibrary, anim:PartAnim)
	{
		super();
		this.library = library;
		this.anim = anim;
	}

	public function showFrame(frame:Float):Void
	{
		while (members.length < anim.layers.length) add(new PartSprite());

		for (i in 0...members.length)
		{
			var sprite:PartSprite = members[i];
			var layer:PartLayer = i < anim.layers.length ? anim.layers[i] : null;
			var key:PartKey = layer != null ? PartAnim.sample(layer, frame) : null;
			var part:Part = key != null && key.visible ? library.parts.get(key.part) : null;
			sprite.visible = part != null;
			if(part == null) continue;

			sprite.setPart(part);
			var m:PartMatrix = PartAnim.matrix(key, layer.px, layer.py, part.w, part.h);
			sprite.m = {a: m.a * size, b: m.b * size, c: m.c * size, d: m.d * size,
				tx: originX + m.tx * size, ty: originY + m.ty * size};
			sprite.alpha = key.alpha;
		}
	}
}
