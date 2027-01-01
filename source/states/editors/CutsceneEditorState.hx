package states.editors;

import backend.Cutscene;
import objects.Character;

// Touch friendly keyframe editor. Every change writes a keyframe at the current time.
class CutsceneEditorState extends MusicBeatState
{
	var song:String;
	var cutscene:Cutscene;
	var actors:Map<String, CutsceneActor> = new Map();

	var camGame:FlxCamera;
	var camUI:FlxCamera;
	var baseZoom:Float = 0.55;

	var target:Int = 0;
	var time:Float = 0;
	var playing:Bool = false;
	var dragging:Bool = false;
	var lastX:Float = 0;
	var lastY:Float = 0;

	var info:FlxText;
	var buttons:Array<{label:FlxText, action:Void->Void}> = [];

	override function create()
	{
		song = PlayState.SONG != null ? PlayState.SONG.song : 'tutorial';
		cutscene = Cutscene.load(song);
		if(cutscene == null) cutscene = new Cutscene();

		camGame = new FlxCamera();
		camUI = new FlxCamera();
		camUI.bgColor.alpha = 0;
		FlxG.cameras.reset(camGame);
		FlxG.cameras.add(camUI, false);
		FlxG.cameras.setDefaultDrawTarget(camGame, true);
		camGame.bgColor = 0xFF33333F;
		camGame.zoom = baseZoom;

		var data = PlayState.SONG;
		addCharacter('gf', 400, 130, data != null && data.gfVersion != null ? data.gfVersion : 'gf', false);
		addCharacter('dad', 100, 100, data != null ? data.player2 : 'dad', false);
		addCharacter('bf', 770, 100, data != null ? data.player1 : 'bf', true);

		info = new FlxText(16, 130, FlxG.width - 32, '', 20);
		info.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		info.cameras = [camUI];
		add(info);

		addButton(0, 0, 'TARGET', function() target = (target + 1) % Cutscene.TARGETS.length);
		addButton(1, 0, 'TIME -', function() time = Math.max(0, time - 0.5));
		addButton(2, 0, 'TIME +', function() time += 0.5);
		addButton(3, 0, 'PLAY', function()
		{
			time = 0;
			playing = true;
		});
		addButton(4, 0, 'SAVE', save);
		addButton(5, 0, 'BACK', function() MusicBeatState.switchState(new MasterEditorMenu()));

		addButton(0, 1, 'SIZE -', function() edit(0, 0, -0.1, 0, 0));
		addButton(1, 1, 'SIZE +', function() edit(0, 0, 0.1, 0, 0));
		addButton(2, 1, 'TURN -', function() edit(0, 0, 0, -15, 0));
		addButton(3, 1, 'TURN +', function() edit(0, 0, 0, 15, 0));
		addButton(4, 1, 'FADE', function() edit(0, 0, 0, 0, -0.25));
		addButton(5, 1, 'DEL KEY', function() cutscene.removeKey(Cutscene.TARGETS[target], time));

		FlxG.mouse.visible = true;
		super.create();
		refresh();
	}

	function addCharacter(name:String, x:Float, y:Float, character:String, isPlayer:Bool):Void
	{
		var char:Character = new Character(x, y, character, isPlayer);
		char.x += char.positionArray[0];
		char.y += char.positionArray[1];
		add(char);
		actors.set(name, new CutsceneActor(char));
	}

	function addButton(column:Int, row:Int, text:String, action:Void->Void):Void
	{
		var label:FlxText = new FlxText(16 + column * 210, 16 + row * 52, 200, text, 30);
		label.setFormat(Paths.font('vcr.ttf'), 30, FlxColor.YELLOW, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		label.cameras = [camUI];
		add(label);
		buttons.push({label: label, action: action});
	}

	function edit(x:Float, y:Float, scale:Float, angle:Float, alpha:Float):Void
	{
		var name:String = Cutscene.TARGETS[target];
		var key = cutscene.sample(name, time);
		key.x += x;
		key.y += y;
		key.scale = Math.max(0.1, key.scale + scale);
		key.angle += angle;
		key.alpha += alpha;
		if(key.alpha < -0.01) key.alpha = 1; // FADE wraps back to fully visible
		key.alpha = Math.max(0, Math.min(1, key.alpha));
		cutscene.setKey(name, key);
	}

	function save():Void
	{
		#if sys
		try
			CoolUtil.showPopUp('Saved to ' + cutscene.save(song), 'Cutscene')
		catch(e:haxe.Exception)
			CoolUtil.showPopUp(e.message, 'Save failed');
		#end
	}

	function refresh():Void
	{
		for (name => actor in actors)
			actor.apply(cutscene.sample(name, time));

		var view = cutscene.sample('camera', time);
		camGame.scroll.set(view.x, view.y);
		camGame.zoom = baseZoom * view.scale;

		var name:String = Cutscene.TARGETS[target];
		var times:Array<String> = [for (key in cutscene.tracks.get(name)) '${key.t}s'];
		info.text = '$song | ${name.toUpperCase()} | time ${time}s\nkeys: ${times.join(" ")}\nDrag to move. Every change adds a keyframe.';
		if(playing) info.text = 'Playing ${Math.floor(time * 10) / 10}s';
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if(playing)
		{
			time += elapsed;
			if(time >= cutscene.length())
			{
				time = cutscene.length();
				playing = false;
			}
		}
		else
		{
			if(FlxG.mouse.justPressed)
			{
				var tapped:Bool = false;
				for (button in buttons)
					if(FlxG.mouse.overlaps(button.label, camUI))
					{
						tapped = true;
						button.action();
						break;
					}
				dragging = !tapped && FlxG.mouse.screenY > 230;
				lastX = FlxG.mouse.screenX;
				lastY = FlxG.mouse.screenY;
			}
			if(!FlxG.mouse.pressed) dragging = false;

			if(dragging)
			{
				var dx:Float = FlxG.mouse.screenX - lastX;
				var dy:Float = FlxG.mouse.screenY - lastY;
				lastX = FlxG.mouse.screenX;
				lastY = FlxG.mouse.screenY;
				if(dx != 0 || dy != 0)
				{
					// dragging the camera moves the view with your finger
					var direction:Float = Cutscene.TARGETS[target] == 'camera' ? -1 : 1;
					edit(dx * direction / camGame.zoom, dy * direction / camGame.zoom, 0, 0, 0);
				}
			}
		}

		if(controls.BACK) MusicBeatState.switchState(new MasterEditorMenu());
		refresh();
	}
}
