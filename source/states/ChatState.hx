package states;

import backend.VibeBot;
import openfl.events.KeyboardEvent;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;

// Chat screen for VibeBot. Works fully offline.
class ChatState extends MusicBeatState
{
	var bot:VibeBot = new VibeBot();
	var input:TextField;
	var log:FlxText;
	var sendButton:FlxText;
	var inputBox:FlxSprite;
	var quickButtons:Array<FlxText> = [];
	var backButton:FlxText;
	var history:Array<String> = [];

	override function create()
	{
		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.color = 0xFF23395B;
		bg.screenCenter();
		add(bg);

		add(makeText(40, 20, 800, 'VIBEBOT (offline, scripted)', 32));
		backButton = makeText(FlxG.width - 200, 20, 160, '< BACK', 32);
		add(backButton);

		inputBox = new FlxSprite(40, 80).makeGraphic(FlxG.width - 280, 56, FlxColor.WHITE);
		add(inputBox);
		sendButton = makeText(FlxG.width - 200, 92, 160, 'SEND', 32);
		add(sendButton);

		// newest messages are on top, so the phone keyboard does not cover them
		// quick replies: chat without opening the keyboard
		var words:Array<String> = ['Hello', 'Joke', 'Song', 'Tip'];
		for (i in 0...words.length)
		{
			var button:FlxText = makeText(40 + i * 220, 156, 200, words[i], 32);
			button.color = FlxColor.YELLOW;
			quickButtons.push(button);
			add(button);
		}

		log = makeText(40, 220, FlxG.width - 80, 'VibeBot: Say hello!', 24);
		add(log);

		input = new TextField();
		input.type = TextFieldType.INPUT;
		input.defaultTextFormat = new TextFormat('_sans', 28, 0x000000);
		input.maxChars = 120;
		input.addEventListener(KeyboardEvent.KEY_DOWN, onKey);
		FlxG.addChildBelowMouse(input);
		placeInput();

		// typed letters must not mute or change the volume
		ClientPrefs.toggleVolumeKeys(false);
		FlxG.mouse.visible = true;

		super.create();
	}

	function makeText(x:Float, y:Float, width:Float, text:String, size:Int):FlxText
	{
		var label:FlxText = new FlxText(x, y, width, text, size);
		label.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		return label;
	}

	// the text field is drawn by OpenFL, so it needs the game's scale applied
	function placeInput():Void
	{
		var scaleX:Float = FlxG.scaleMode.scale.x;
		var scaleY:Float = FlxG.scaleMode.scale.y;
		input.scaleX = scaleX;
		input.scaleY = scaleY;
		input.x = 50 * scaleX;
		input.y = 90 * scaleY;
		input.width = FlxG.width - 300;
		input.height = 40;
	}

	function onKey(event:KeyboardEvent):Void
	{
		if(event.keyCode == 13) send();
	}

	function send():Void
	{
		var message:String = StringTools.trim(input.text);
		if(message.length == 0) return;
		input.text = '';
		say(message);
	}

	function say(message:String):Void
	{
		history.unshift('You: $message\nVibeBot: ${bot.reply(message)}');
		if(history.length > 4) history.pop();
		log.text = history.join('\n\n');
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		placeInput();

		var back:Bool = FlxG.keys.justPressed.ESCAPE;
		#if android
		back = back || FlxG.android.justReleased.BACK;
		#end

		if(FlxG.mouse.justPressed)
		{
			if(FlxG.mouse.overlaps(sendButton)) send();
			else if(FlxG.mouse.overlaps(backButton)) back = true;
			else if(FlxG.mouse.overlaps(inputBox))
			{
				// focusing again reopens a keyboard the player has closed
				FlxG.stage.focus = null;
				FlxG.stage.focus = input;
			}
			else for (button in quickButtons)
				if(FlxG.mouse.overlaps(button)) say(button.text);
		}

		if(back)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			MusicBeatState.switchState(new MainMenuState());
		}
	}

	override function destroy()
	{
		input.removeEventListener(KeyboardEvent.KEY_DOWN, onKey);
		FlxG.removeChild(input);
		ClientPrefs.toggleVolumeKeys(true);
		FlxG.mouse.visible = false;
		super.destroy();
	}
}
