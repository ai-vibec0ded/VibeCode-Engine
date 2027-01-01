package backend;

import openfl.display.BitmapData;
import flixel.graphics.frames.FlxFrame;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.math.FlxRect;
import haxe.Json;

typedef Part = {name:String, frame:FlxFrame, frames:FlxAtlasFrames, w:Float, h:Float, rotated:Bool};

// A folder in mods/images/cutscene_parts/ holding spritemap JSON + PNG (and optionally Animation.json)
class PartLibrary
{
	public var name:String;
	public var folder:String;
	public var parts:Map<String, Part> = new Map();
	public var names:Array<String> = [];

	static final BASE:String = 'images/cutscene_parts';

	function new(name:String, folder:String)
	{
		this.name = name;
		this.folder = folder;
	}

	// folder name -> full path, from the loaded mod, the global mods and mods/ itself
	public static function folders():Map<String, String>
	{
		var found:Map<String, String> = new Map();
		#if MODS_ALLOWED
		var roots:Array<String> = [];
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			roots.push(Paths.mods(Mods.currentModDirectory + '/' + BASE));
		for (mod in Mods.getGlobalMods())
			roots.push(Paths.mods('$mod/$BASE'));
		roots.push(Paths.mods(BASE));

		for (root in roots)
		{
			if(!FileSystem.exists(root) || !FileSystem.isDirectory(root)) continue;
			for (entry in FileSystem.readDirectory(root))
				if(!found.exists(entry) && FileSystem.isDirectory('$root/$entry'))
					found.set(entry, '$root/$entry');
		}
		#end
		return found;
	}

	public static function readText(path:String):String
	{
		#if sys
		if(!FileSystem.exists(path)) return null;
		var raw:String = File.getContent(path);
		var start:Int = raw.indexOf('{'); // skips a byte order mark
		return start > 0 ? raw.substr(start) : raw;
		#else
		return null;
		#end
	}

	public static function load(name:String):PartLibrary
	{
		var folder:String = folders().get(name);
		if(folder == null) return null;

		var library:PartLibrary = new PartLibrary(name, folder);
		#if sys
		for (file in FileSystem.readDirectory(folder))
		{
			if(!file.startsWith('spritemap') || !file.endsWith('.json')) continue;
			try
				library.addSpritemap('$folder/$file', '$folder/${file.substr(0, file.length - 5)}.png')
			catch(e:haxe.Exception)
				trace('Broken spritemap $file: ${e.message}');
		}
		#end
		library.names.sort(compareNames);
		return library.names.length > 0 ? library : null;
	}

	static function compareNames(a:String, b:String):Int
	{
		var x:Null<Int> = Std.parseInt(a);
		var y:Null<Int> = Std.parseInt(b);
		return x != null && y != null ? x - y : Reflect.compare(a, b);
	}

	function addSpritemap(jsonPath:String, imagePath:String):Void
	{
		#if sys
		var raw:String = readText(jsonPath);
		if(raw == null || !FileSystem.exists(imagePath)) return;

		var graphic = Paths.currentTrackedAssets.get(imagePath);
		if(graphic == null)
			graphic = Paths.cacheBitmap(imagePath, BitmapData.fromFile(imagePath), false);
		else
			Paths.localTrackedAssets.push(imagePath);

		var frames:FlxAtlasFrames = new FlxAtlasFrames(graphic);
		var sprites:Array<Dynamic> = cast Json.parse(raw).ATLAS.SPRITES;
		for (entry in sprites)
		{
			var s:Dynamic = entry.SPRITE;
			var partName:String = Std.string(s.name);
			var w:Float = s.w;
			var h:Float = s.h;
			var rotated:Bool = s.rotated == true;
			var frame:FlxFrame = frames.addAtlasFrame(FlxRect.get(s.x, s.y, w, h), FlxPoint.get(w, h), FlxPoint.get(0, 0), partName);
			// a rotated part is stored sideways in the sheet
			if(!parts.exists(partName)) names.push(partName);
			parts.set(partName, {name: partName, frame: frame, frames: frames, w: rotated ? h : w, h: rotated ? w : h, rotated: rotated});
		}
		#end
	}

	public function sizes():Map<String, Array<Float>>
		return [for (part in parts) part.name => [part.w, part.h]];

	// saved animations in this folder, without the extension
	public function animations():Array<String>
	{
		var result:Array<String> = [];
		#if sys
		for (file in FileSystem.readDirectory(folder))
			if(file.endsWith('.vanim.json'))
				result.push(file.substr(0, file.length - '.vanim.json'.length));
		#end
		result.sort(Reflect.compare);
		return result;
	}

	public function loadAnimation(anim:String):PartAnim
	{
		var raw:String = readText('$folder/$anim.vanim.json');
		if(raw == null) return null;
		try
			return PartAnim.fromJson(raw)
		catch(e:haxe.Exception)
			trace('Broken animation $anim: ${e.message}');
		return null;
	}
}
