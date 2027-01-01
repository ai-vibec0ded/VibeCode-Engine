package objects;

// Fills up as you hit notes. Full meter = VIBE MODE, until your next miss.
// Visual only: it never changes score, health or rating.
class VibeMeter extends FlxSpriteGroup
{
	static inline var WIDTH:Int = 200;
	static inline var HEIGHT:Int = 14;
	static inline var GAIN:Float = 0.04; // 25 notes to fill

	public var charge(default, null):Float = 0;
	public var active_vibe(get, never):Bool;

	var fill:FlxSprite;
	var label:FlxText;
	var hue:Float = 0;

	public function new(x:Float, y:Float)
	{
		super(x, y);

		add(new FlxSprite().makeGraphic(WIDTH + 6, HEIGHT + 6, FlxColor.BLACK));

		fill = new FlxSprite(3, 3).makeGraphic(WIDTH, HEIGHT, FlxColor.WHITE);
		fill.origin.x = 0;
		add(fill);

		label = new FlxText(0, -22, WIDTH + 6, 'VIBE', 18);
		label.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(label);

		refresh();
	}

	inline function get_active_vibe():Bool
		return charge >= 1;

	// returns true only on the hit that turns VIBE MODE on
	public function hit():Bool
	{
		if(active_vibe) return false;
		charge = Math.min(1, charge + GAIN);
		if(charge > 0.999) charge = 1;
		refresh();
		return active_vibe;
	}

	public function miss():Void
	{
		charge = 0;
		refresh();
	}

	function refresh():Void
	{
		fill.scale.x = charge;
		fill.color = 0xFF00C2FF;
		label.color = FlxColor.WHITE;
		label.text = active_vibe ? 'VIBE MODE!' : 'VIBE';
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if(active_vibe && ClientPrefs.data.flashing)
		{
			hue = (hue + elapsed * 180) % 360;
			fill.color = label.color = FlxColor.fromHSB(hue, 0.8, 1);
		}
	}
}
