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
	public var streak(default, null):Int = 0;
	public var best(default, null):Int = 0;

	var fill:FlxSprite;
	var label:FlxText;
	var bestLabel:FlxText;
	var hue:Float = 0;

	public function new(x:Float, y:Float, best:Int = 0)
	{
		super(x, y);
		this.best = best;

		add(new FlxSprite().makeGraphic(WIDTH + 6, HEIGHT + 6, FlxColor.BLACK));

		fill = new FlxSprite(3, 3).makeGraphic(WIDTH, HEIGHT, FlxColor.WHITE);
		fill.origin.x = 0;
		add(fill);

		label = new FlxText(0, -22, WIDTH + 6, 'VIBE', 18);
		label.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(label);

		bestLabel = new FlxText(0, HEIGHT + 8, WIDTH + 6, '', 14);
		bestLabel.setFormat(Paths.font("vcr.ttf"), 14, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(bestLabel);

		refresh();
	}

	inline function get_active_vibe():Bool
		return charge >= 1;

	// returns true only on the hit that turns VIBE MODE on
	public function hit():Bool
	{
		streak++;
		if(streak > best) best = streak;

		if(active_vibe)
		{
			updateText();
			return false;
		}
		charge = Math.min(1, charge + GAIN);
		if(charge > 0.999) charge = 1;
		refresh();
		return active_vibe;
	}

	public function miss():Void
	{
		charge = 0;
		streak = 0;
		refresh();
	}

	function refresh():Void
	{
		fill.scale.x = charge;
		fill.color = 0xFF00C2FF;
		label.color = FlxColor.WHITE;
		updateText();
	}

	function updateText():Void
	{
		label.text = (active_vibe ? 'VIBE MODE!' : 'VIBE') + (streak > 0 ? ' x$streak' : '');
		bestLabel.text = 'BEST: $best';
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
