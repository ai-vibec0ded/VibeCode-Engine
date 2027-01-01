package substates;

import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;

// Type part of a song name, then tap a result
class SongSearchSubState extends MusicBeatSubstate
{
	var names:Array<String>;
	var onPick:Int->Void;
	var input:TextField;
	var results:Array<FlxText> = [];
	var matches:Array<Int> = [];
	var closeButton:FlxText;
	var lastQuery:String = null;

	public function new(names:Array<String>, onPick:Int->Void)
	{
		super();
		this.names = names;
		this.onPick = onPick;
	}

	override function create()
	{
		super.create();
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		bg.alpha = 0.9;
		add(bg);
		add(new FlxSprite(40, 40).makeGraphic(800, 56, FlxColor.WHITE));

		closeButton = makeText(880, 50, 'CLOSE');
		for (i in 0...6)
			results.push(makeText(40, 130 + i * 60, ''));

		input = new TextField();
		input.type = TextFieldType.INPUT;
		input.defaultTextFormat = new TextFormat('_sans', 28, 0x000000);
		input.maxChars = 60;
		FlxG.addChildBelowMouse(input);
		placeInput();
		FlxG.stage.focus = input;

		ClientPrefs.toggleVolumeKeys(false);
		FlxG.mouse.visible = true;
	}

	function makeText(x:Float, y:Float, text:String):FlxText
	{
		var label:FlxText = new FlxText(x, y, 0, text, 32);
		label.setFormat(Paths.font('vcr.ttf'), 32, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		label.scrollFactor.set();
		add(label);
		return label;
	}

	function placeInput():Void
	{
		input.scaleX = FlxG.scaleMode.scale.x;
		input.scaleY = FlxG.scaleMode.scale.y;
		input.x = 50 * input.scaleX;
		input.y = 50 * input.scaleY;
		input.width = 780;
		input.height = 40;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		placeInput();

		var query:String = StringTools.trim(input.text).toLowerCase();
		if(query != lastQuery)
		{
			lastQuery = query;
			matches = [for (i in 0...names.length) if(names[i].toLowerCase().indexOf(query) >= 0) i];
			for (i => label in results)
				label.text = i < matches.length ? names[matches[i]] : '';
		}

		var leave:Bool = FlxG.keys.justPressed.ESCAPE;
		#if android
		leave = leave || FlxG.android.justReleased.BACK;
		#end

		if(FlxG.keys.justPressed.ENTER && matches.length > 0) pick(0);
		else if(FlxG.mouse.justPressed)
		{
			if(FlxG.mouse.overlaps(closeButton, camera)) leave = true;
			else for (i => label in results)
				if(i < matches.length && FlxG.mouse.overlaps(label, camera))
				{
					pick(i);
					return;
				}
		}

		if(leave) close();
	}

	function pick(result:Int):Void
	{
		onPick(matches[result]);
		close();
	}

	override function destroy()
	{
		FlxG.removeChild(input);
		ClientPrefs.toggleVolumeKeys(true);
		FlxG.mouse.visible = false;
		super.destroy();
	}
}
