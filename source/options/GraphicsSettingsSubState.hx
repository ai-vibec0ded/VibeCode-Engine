package options;

import objects.Character;

class GraphicsSettingsSubState extends BaseOptionsMenu
{
	var antialiasingOption:Int;
	var boyfriend:Character = null;
	public function new()
	{
		title = 'Graphics';
		rpcTitle = 'Graphics Settings Menu'; //for Discord Rich Presence

		boyfriend = new Character(840, 170, 'bf', true);
		boyfriend.setGraphicSize(Std.int(boyfriend.width * 0.75));
		boyfriend.updateHitbox();
		boyfriend.dance();
		boyfriend.animation.finishCallback = function (name:String) boyfriend.dance();
		boyfriend.visible = false;

		var option:Option = new Option('Potato Mode',
			'One switch for weak phones: turns on Low Quality and\nGPU Caching, turns off Anti-Aliasing, Shaders and Splashes.',
			'potatoMode',
			'bool');
		option.onChange = onChangePotatoMode;
		addOption(option);

		#if (android || desktop)
		var option:Option = new Option('Render Video (Beta)',
			'Freeplay songs are played by botplay and saved as a video\nin the renders folder. No audio. Slower than real time.',
			'renderVideo',
			'bool');
		addOption(option);

		var option:Option = new Option('Render Half Resolution',
			'Renders at 360p instead of 720p. Faster, smaller file.',
			'renderHalfRes',
			'bool');
		addOption(option);
		#end

		//I'd suggest using "Low Quality" as an example for making your own option since it is the simplest here
		var option:Option = new Option('Low Quality', //Name
			'If checked, disables some background details,\ndecreases loading times and improves performance.', //Description
			'lowQuality', //Save data variable name
			'bool'); //Variable type
		addOption(option);

		var option:Option = new Option('Anti-Aliasing',
			'If unchecked, disables anti-aliasing, increases performance\nat the cost of sharper visuals.',
			'antialiasing',
			'bool');
		option.onChange = onChangeAntiAliasing; //Changing onChange is only needed if you want to make a special interaction after it changes the value
		addOption(option);
		antialiasingOption = optionsArray.length-1;

		var option:Option = new Option('Shaders', //Name
			"If unchecked, disables shaders.\nIt's used for some visual effects, and also CPU intensive for weaker " + Main.platform + ".", //Description
			'shaders',
			'bool');
		addOption(option);

		var option:Option = new Option('GPU Caching', //Name
			"If checked, allows the GPU to be used for caching textures, decreasing RAM usage.", //Description
			'cacheOnGPU',
			'bool');
		addOption(option);

		#if !html5 //Apparently other framerates isn't correctly supported on Browser? Probably it has some V-Sync shit enabled by default, idk
		var option:Option = new Option('Framerate',
			"Pretty self explanatory, isn't it?",
			'framerate',
			'int');
		addOption(option);

		final refreshRate:Int = FlxG.stage.application.window.displayMode.refreshRate;
		option.minValue = 60;
		option.maxValue = 240;
		option.defaultValue = Std.int(FlxMath.bound(refreshRate, option.minValue, option.maxValue));
		option.displayFormat = '%v FPS';
		option.onChange = onChangeFramerate;
		#end

		super();
		insert(1, boyfriend);
	}

	function onChangePotatoMode()
	{
		var data = ClientPrefs.data;
		if(data.potatoMode)
		{
			data.potatoBackup = [data.lowQuality, data.antialiasing, data.shaders, data.splashAlpha, data.cacheOnGPU];
			data.cacheOnGPU = true; // keeps textures on the GPU to save RAM
			data.lowQuality = true;
			data.antialiasing = false;
			data.shaders = false;
			data.splashAlpha = 0;
		}
		else if(data.potatoBackup != null)
		{
			data.lowQuality = data.potatoBackup[0];
			data.antialiasing = data.potatoBackup[1];
			data.shaders = data.potatoBackup[2];
			data.splashAlpha = data.potatoBackup[3];
			data.cacheOnGPU = data.potatoBackup[4];
			data.potatoBackup = null;
		}
		onChangeAntiAliasing();
		reloadCheckboxes();
	}

	function onChangeAntiAliasing()
	{
		for (sprite in members)
		{
			var sprite:FlxSprite = cast sprite;
			if(sprite != null && (sprite is FlxSprite) && !(sprite is FlxText)) {
				sprite.antialiasing = ClientPrefs.data.antialiasing;
			}
		}
	}

	function onChangeFramerate()
	{
		if(ClientPrefs.data.framerate > FlxG.drawFramerate)
		{
			FlxG.updateFramerate = ClientPrefs.data.framerate;
			FlxG.drawFramerate = ClientPrefs.data.framerate;
		}
		else
		{
			FlxG.drawFramerate = ClientPrefs.data.framerate;
			FlxG.updateFramerate = ClientPrefs.data.framerate;
		}
	}

	override function changeSelection(change:Int = 0)
	{
		super.changeSelection(change);
		boyfriend.visible = (antialiasingOption == curSelected);
	}
}
