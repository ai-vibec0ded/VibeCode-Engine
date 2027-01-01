package backend;

import haxe.Json;

typedef CutsceneKey = {t:Float, x:Float, y:Float, scale:Float, angle:Float, alpha:Float};

// A part animation placed in the cutscene. x/y are relative to the editor's stage (BF at 770, 100).
typedef CutscenePuppet = {atlas:String, anim:String, x:Float, y:Float, scale:Float, start:Float, duration:Float, loop:Bool};

// Keyframe cutscene, saved as data/<song>/cutscene.json.
// x/y are offsets and scale multiplies the normal size, so it works on any stage.
class Cutscene
{
	public static final TARGETS:Array<String> = ['bf', 'gf', 'dad', 'camera'];

	public var tracks:Map<String, Array<CutsceneKey>> = new Map();
	public var puppets:Array<CutscenePuppet> = [];

	public function new()
	{
		for (name in TARGETS) tracks.set(name, []);
	}

	public function length():Float
	{
		var end:Float = 0;
		for (keys in tracks)
			if(keys.length > 0) end = Math.max(end, keys[keys.length - 1].t);
		for (puppet in puppets)
			end = Math.max(end, puppet.start + puppet.duration);
		return end;
	}

	public function sample(name:String, time:Float):CutsceneKey
	{
		var keys:Array<CutsceneKey> = tracks.get(name);
		if(keys.length == 0) return {t: time, x: 0, y: 0, scale: 1, angle: 0, alpha: 1};

		var from:CutsceneKey = keys[0];
		var to:CutsceneKey = keys[0];
		for (key in keys)
		{
			to = key;
			if(key.t > time) break;
			from = key;
		}

		var ratio:Float = to.t > from.t ? Math.max(0, Math.min(1, (time - from.t) / (to.t - from.t))) : 0;
		ratio = ratio * ratio * (3 - 2 * ratio); // ease in and out
		inline function mix(a:Float, b:Float):Float return a + (b - a) * ratio;

		return {t: time, x: mix(from.x, to.x), y: mix(from.y, to.y), scale: mix(from.scale, to.scale),
			angle: mix(from.angle, to.angle), alpha: mix(from.alpha, to.alpha)};
	}

	public function setKey(name:String, key:CutsceneKey):Void
	{
		removeKey(name, key.t);
		var keys:Array<CutsceneKey> = tracks.get(name);
		keys.push({t: key.t, x: key.x, y: key.y, scale: key.scale, angle: key.angle, alpha: key.alpha});
		keys.sort(function(a, b) return a.t < b.t ? -1 : (a.t > b.t ? 1 : 0));
	}

	public function removeKey(name:String, time:Float):Void
	{
		var keys:Array<CutsceneKey> = tracks.get(name);
		for (key in keys.copy())
			if(Math.abs(key.t - time) < 0.01) keys.remove(key);
	}

	public static function load(song:String):Cutscene
	{
		var file:String = 'data/${Paths.formatToSongPath(song)}/cutscene.json';
		var raw:String = null;
		#if sys
		#if MODS_ALLOWED
		var modded:String = Paths.modFolders(file);
		if(FileSystem.exists(modded)) raw = File.getContent(modded);
		#end
		if(raw == null)
		{
			var path:String = Paths.getPath(file, TEXT);
			if(openfl.utils.Assets.exists(path)) raw = openfl.utils.Assets.getText(path);
		}
		#end
		if(raw == null) return null;

		try
		{
			var data:Dynamic = Json.parse(raw);
			var cutscene:Cutscene = new Cutscene();
			for (name in TARGETS)
			{
				var keys:Array<CutsceneKey> = cast Reflect.field(data.tracks, name);
				if(keys != null) cutscene.tracks.set(name, keys);
			}
			if(data.puppets != null) cutscene.puppets = cast data.puppets;
			return cutscene;
		}
		catch(e:haxe.Exception)
		{
			trace('Broken cutscene file: ${e.message}');
			return null;
		}
	}

	#if sys
	// returns the path that was written
	public function save(song:String):String
	{
		var folder:String = 'data/' + Paths.formatToSongPath(song);
		#if MODS_ALLOWED
		folder = Paths.mods(folder);
		#end
		if(!FileSystem.exists(folder)) FileSystem.createDirectory(folder);

		var data:Dynamic = {};
		for (name in TARGETS) Reflect.setField(data, name, tracks.get(name));
		File.saveContent('$folder/cutscene.json', Json.stringify({tracks: data, puppets: puppets}, null, '\t'));
		return '$folder/cutscene.json';
	}
	#end
}

// Remembers a sprite's normal pose and applies keyframes on top of it
class CutsceneActor
{
	public var sprite:FlxSprite;
	var x:Float;
	var y:Float;
	var scaleX:Float;
	var scaleY:Float;
	var angle:Float;
	var alpha:Float;

	public function new(sprite:FlxSprite)
	{
		this.sprite = sprite;
		x = sprite.x;
		y = sprite.y;
		scaleX = sprite.scale.x;
		scaleY = sprite.scale.y;
		angle = sprite.angle;
		alpha = sprite.alpha;
	}

	public function apply(key:CutsceneKey):Void
	{
		sprite.setPosition(x + key.x, y + key.y);
		sprite.scale.set(scaleX * key.scale, scaleY * key.scale);
		sprite.angle = angle + key.angle;
		sprite.alpha = alpha * key.alpha;
	}

	public function restore():Void
		apply({t: 0, x: 0, y: 0, scale: 1, angle: 0, alpha: 1});
}

// Loads and animates one CutscenePuppet
class CutsceneAnimation
{
	public var entry:CutscenePuppet;
	public var puppet:objects.Puppet;

	// returns null when the parts or the animation are missing
	public static function create(entry:CutscenePuppet, offsetX:Float = 0, offsetY:Float = 0):CutsceneAnimation
	{
		var library:PartLibrary = PartLibrary.load(entry.atlas);
		var anim:PartAnim = library != null ? library.loadAnimation(entry.anim) : null;
		if(anim == null) return null;

		var result:CutsceneAnimation = new CutsceneAnimation();
		result.entry = entry;
		result.puppet = new objects.Puppet(library, anim);
		result.offsetX = offsetX;
		result.offsetY = offsetY;
		return result;
	}

	var offsetX:Float = 0;
	var offsetY:Float = 0;

	function new() {}

	public function apply(time:Float):Void
	{
		puppet.visible = time >= entry.start;
		if(!puppet.visible) return;

		var anim:PartAnim = puppet.anim;
		var frame:Float = (time - entry.start) * anim.fps;
		if(entry.loop) frame %= anim.length;
		else frame = Math.min(frame, anim.length - 1);

		puppet.originX = entry.x + offsetX;
		puppet.originY = entry.y + offsetY;
		puppet.size = entry.scale;
		puppet.showFrame(Math.floor(frame));
	}
}
