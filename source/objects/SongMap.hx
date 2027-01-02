package objects;

// Pause menu timeline: how far you are, and where you missed (red marks).
class SongMap extends FlxSpriteGroup
{
	static inline var WIDTH:Int = 600;
	static inline var HEIGHT:Int = 16;

	public function new(x:Float, y:Float, position:Float, length:Float, missTimes:Array<Float>)
	{
		super(x, y);
		add(block(-6, -26, WIDTH + 12, HEIGHT + 32, 0xCC000000));
		add(block(0, 0, WIDTH, HEIGHT, 0xFF404040));

		var progress:Int = Std.int(WIDTH * ratio(position, length));
		if(progress > 0) add(block(0, 0, progress, HEIGHT, 0xFF00C2FF));

		// one mark per pixel column is enough, however many misses there are
		var drawn:Map<Int, Bool> = new Map();
		for (time in missTimes)
		{
			var column:Int = Std.int((WIDTH - 3) * ratio(time, length));
			if(drawn.exists(column)) continue;
			drawn.set(column, true);
			add(block(column, 0, 3, HEIGHT, FlxColor.RED));
		}

		var label:FlxText = new FlxText(0, -24, WIDTH, 'SONG MAP - Misses: ${missTimes.length}', 18);
		label.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, CENTER);
		add(label);
	}

	function ratio(time:Float, length:Float):Float
		return length > 0 ? Math.max(0, Math.min(1, time / length)) : 0;

	function block(x:Float, y:Float, width:Int, height:Int, color:FlxColor):FlxSprite
		return new FlxSprite(x, y).makeGraphic(width, height, color);
}
