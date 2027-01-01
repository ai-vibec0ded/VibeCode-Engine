package states.editors;

import backend.PartAnim;
import backend.PartLibrary;
import backend.AnimateImport;
import objects.Puppet;
import haxe.Json;

private typedef Button = {bg:FlxSprite, label:FlxText, action:Void->Void};

// Touch friendly editor: build animations out of the loose parts of a sprite atlas
class PartAnimatorState extends MusicBeatState
{
	static final TOOLS:Array<String> = ['MOVE', 'ROTATE', 'SIZE', 'STRETCH', 'SKEW', 'FADE', 'PIVOT'];
	static final PER_PAGE:Int = 32;

	var library:PartLibrary;
	var atlasNames:Array<String> = [];
	var atlas:Int = 0;
	var anim:PartAnim = new PartAnim();
	var animName:String = 'anim1';
	var puppet:Puppet;

	var camGame:FlxCamera;
	var camUI:FlxCamera;

	var layer:Int = -1;
	var frame:Int = 0;
	var tool:Int = 0;
	var playTime:Float = -1;
	var importIndex:Int = -1;
	var undoStack:Array<String> = [];
	var unsaved:Bool = false;
	var askedToLeave:Bool = false;
	var message:String = '';

	var dragging:Bool = false;
	var scrubbing:Bool = false;
	var dragSaved:Bool = false;
	var lastX:Float = 0;
	var lastY:Float = 0;

	var buttons:Array<Button> = [];
	var info:FlxText;
	var pivotDot:FlxSprite;
	var playhead:FlxSprite;
	var keyMarks:FlxTypedGroup<FlxSprite>;

	// part picker overlay
	var picker:FlxTypedGroup<flixel.FlxBasic>;
	var pickerParts:Array<PartSprite> = [];
	var page:Int = 0;
	var swapping:Bool = false;

	override function create()
	{
		camGame = new FlxCamera();
		camUI = new FlxCamera();
		camUI.bgColor.alpha = 0;
		FlxG.cameras.reset(camGame);
		FlxG.cameras.add(camUI, false);
		FlxG.cameras.setDefaultDrawTarget(camGame, true);
		camGame.bgColor = 0xFF33333F;
		camGame.scroll.set(-FlxG.width / 2, -FlxG.height / 2); // 0,0 is the middle of the screen

		var lineX:FlxSprite = new FlxSprite(-1000, 0).makeGraphic(2000, 1, 0x55FFFFFF);
		var lineY:FlxSprite = new FlxSprite(0, -1000).makeGraphic(1, 2000, 0x55FFFFFF);
		add(lineX);
		add(lineY);

		for (name in PartLibrary.folders().keys()) atlasNames.push(name);
		atlasNames.sort(Reflect.compare);
		puppet = new Puppet(null, anim);
		add(puppet);

		pivotDot = new FlxSprite().makeGraphic(12, 12, 0xFFFF3366);
		add(pivotDot);

		var row:Array<Array<Dynamic>> = [
			['ATLAS', nextAtlas], ['PARTS', function() openPicker(false)], ['SWAP', function() openPicker(true)],
			['IMPORT', importNext], ['OPEN', openNext], ['NEW', newAnim], ['SAVE', save], ['BACK', leave]
		];
		for (i in 0...row.length) addButton(8 + i * 158, 8, 150, row[i][0], row[i][1]);

		row = [
			['TOOL', function() tool = (tool + 1) % TOOLS.length], ['LAYER', nextLayer], ['UNDO', undo],
			['KEY', addKey], ['DEL KEY', deleteKey], ['TWEEN', function() change(function(k) k.tween = !k.tween)],
			['HIDE', function() change(function(k) k.visible = !k.visible)], ['FLIP', function() change(function(k) k.sx = -k.sx)]
		];
		for (i in 0...row.length) addButton(8 + i * 158, 56, 150, row[i][0], row[i][1]);

		row = [
			['TO FRONT', function() reorder(1)], ['TO BACK', function() reorder(-1)], ['DEL PART', deleteLayer],
			['LENGTH -', function() resize(-6)], ['LENGTH +', function() resize(6)],
			['ZOOM -', function() camGame.zoom = Math.max(0.25, camGame.zoom - 0.25)],
			['ZOOM +', function() camGame.zoom = Math.min(3, camGame.zoom + 0.25)], ['PLAY', togglePlay]
		];
		for (i in 0...row.length) addButton(8 + i * 158, 104, 150, row[i][0], row[i][1]);

		info = text(12, 156, FlxG.width - 24, 20);
		add(info);

		addButton(8, 660, 70, '<', function() frame = Std.int(Math.max(0, frame - 1)));
		addButton(FlxG.width - 78, 660, 70, '>', function() frame = Std.int(Math.min(anim.length - 1, frame + 1)));
		var timeline:FlxSprite = new FlxSprite(90, 660).makeGraphic(FlxG.width - 180, 44, 0xFF101018);
		timeline.cameras = [camUI];
		add(timeline);
		keyMarks = new FlxTypedGroup<FlxSprite>();
		keyMarks.cameras = [camUI];
		add(keyMarks);
		playhead = new FlxSprite(90, 656).makeGraphic(4, 52, 0xFFFFFF00);
		playhead.cameras = [camUI];
		add(playhead);

		picker = new FlxTypedGroup<flixel.FlxBasic>();
		picker.cameras = [camUI];
		add(picker);

		loadAtlas(0);
		FlxG.mouse.visible = true;
		super.create();
	}

	function text(x:Float, y:Float, width:Float, size:Int):FlxText
	{
		var result:FlxText = new FlxText(x, y, width, '', size);
		result.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		result.cameras = [camUI];
		return result;
	}

	function addButton(x:Float, y:Float, width:Int, name:String, action:Void->Void):Void
	{
		var bg:FlxSprite = new FlxSprite(x, y).makeGraphic(width, 44, 0xCC000000);
		bg.cameras = [camUI];
		add(bg);
		var label:FlxText = text(x, y + 9, width, 24);
		label.alignment = CENTER;
		label.text = name;
		add(label);
		buttons.push({bg: bg, label: label, action: action});
	}

	function loadAtlas(index:Int):Void
	{
		atlas = index;
		library = atlasNames.length > 0 ? PartLibrary.load(atlasNames[atlas]) : null;
		puppet.library = library;
		importIndex = -1;
		if(library == null)
		{
			var where:String = #if MODS_ALLOWED Paths.mods('images/cutscene_parts/<name>/') #else 'mods/images/cutscene_parts/<name>/' #end;
			message = 'No parts found. Put spritemap1.json + spritemap1.png in:\n$where';
		}
		else
			message = '${library.names.length} parts loaded';
		newAnim();
	}

	function nextAtlas():Void
	{
		if(atlasNames.length == 0 || !confirmLoss()) return;
		loadAtlas((atlas + 1) % atlasNames.length);
	}

	function newAnim():Void
	{
		if(!confirmLoss()) return;
		var used:Array<String> = library != null ? library.animations() : [];
		var number:Int = 1;
		while (used.contains('anim$number')) number++;
		show(new PartAnim(), 'anim$number');
	}

	function show(value:PartAnim, name:String):Void
	{
		anim = value;
		animName = name;
		puppet.anim = value;
		layer = value.layers.length - 1;
		frame = 0;
		playTime = -1;
		undoStack = [];
		unsaved = false;
	}

	// a second press confirms throwing away changes
	function confirmLoss():Bool
	{
		if(!unsaved || askedToLeave) return true;
		askedToLeave = true;
		message = 'Not saved yet! Press again to throw the changes away.';
		return false;
	}

	function openNext():Void
	{
		if(library == null) return;
		var list:Array<String> = library.animations();
		if(list.length == 0)
		{
			message = 'Nothing saved yet';
			return;
		}
		if(!confirmLoss()) return;
		var name:String = list[(list.indexOf(animName) + 1) % list.length];
		var loaded:PartAnim = library.loadAnimation(name);
		if(loaded == null) message = 'Could not open $name';
		else
		{
			show(loaded, name);
			message = 'Opened $name';
		}
	}

	function importNext():Void
	{
		if(library == null || !confirmLoss()) return;
		var raw:String = PartLibrary.readText(library.folder + '/Animation.json');
		if(raw == null)
		{
			message = 'No Animation.json in this atlas folder';
			return;
		}
		try
		{
			var importer:AnimateImport = new AnimateImport(Json.parse(raw));
			var choices:Array<String> = importer.choices();
			importIndex = (importIndex + 1) % choices.length;
			var choice:String = choices[importIndex];
			var name:String = choice.replace('animations/', '').replace('(', '').replace(')', '').replace('/', '-').replace(' ', '-');
			show(importer.build(choice, library.sizes()), name);
			message = 'Imported "$choice" (${importIndex + 1}/${choices.length}). IMPORT again for the next one.';
		}
		catch(e:haxe.Exception)
			message = 'Import failed: ${e.message}';
	}

	function save():Void
	{
		#if sys
		if(library == null) return;
		try
		{
			File.saveContent('${library.folder}/$animName.vanim.json', anim.toJson());
			unsaved = false;
			message = 'Saved $animName.vanim.json';
		}
		catch(e:haxe.Exception)
			message = 'Save failed: ${e.message}';
		#end
	}

	function leave():Void
	{
		if(confirmLoss()) MusicBeatState.switchState(new MasterEditorMenu());
	}

	// call before changing anything
	function remember():Void
	{
		undoStack.push(anim.toJson());
		if(undoStack.length > 40) undoStack.shift();
		unsaved = true;
		askedToLeave = false;
	}

	function undo():Void
	{
		if(undoStack.length == 0) return;
		anim = PartAnim.fromJson(undoStack.pop());
		puppet.anim = anim;
		layer = Std.int(Math.min(layer, anim.layers.length - 1));
		frame = Std.int(Math.min(frame, anim.length - 1));
	}

	function selected():PartLayer
		return layer >= 0 && layer < anim.layers.length ? anim.layers[layer] : null;

	// the selected layer's key at the current frame, creating it when needed
	function keyHere():PartKey
	{
		var current:PartLayer = selected();
		if(current == null) return null;
		var key:PartKey = PartAnim.sample(current, frame);
		if(key == null) key = PartAnim.copyKey(current.keys[0]);
		key.f = frame;
		PartAnim.setKey(current, key);
		return key;
	}

	function change(edit:PartKey->Void):Void
	{
		if(selected() == null) return;
		remember();
		edit(keyHere());
	}

	function addKey():Void
		change(function(k) {});

	function deleteKey():Void
	{
		var current:PartLayer = selected();
		if(current == null || current.keys.length < 2) return; // use DEL PART for the last one
		remember();
		PartAnim.removeKey(current, frame);
	}

	function deleteLayer():Void
	{
		if(selected() == null) return;
		remember();
		anim.layers.splice(layer, 1);
		layer = Std.int(Math.min(layer, anim.layers.length - 1));
	}

	function reorder(direction:Int):Void
	{
		var other:Int = layer + direction;
		if(selected() == null || other < 0 || other >= anim.layers.length) return;
		remember();
		var moved:PartLayer = anim.layers.splice(layer, 1)[0];
		anim.layers.insert(other, moved);
		layer = other;
	}

	function nextLayer():Void
	{
		if(anim.layers.length > 0) layer = (layer + 1) % anim.layers.length;
	}

	function resize(amount:Int):Void
	{
		remember();
		anim.length = Std.int(Math.max(6, anim.length + amount));
		frame = Std.int(Math.min(frame, anim.length - 1));
	}

	function togglePlay():Void
		playTime = playTime < 0 ? 0 : -1;

	// ---- part picker ----

	function openPicker(swap:Bool):Void
	{
		if(library == null || (swap && selected() == null)) return;
		swapping = swap;
		playTime = -1;
		fillPicker();
	}

	function closePicker():Void
	{
		for (item in picker.members.copy())
		{
			picker.remove(item, true);
			item.destroy();
		}
		pickerParts = [];
	}

	function fillPicker():Void
	{
		closePicker();
		var shade:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xEE101018);
		shade.cameras = [camUI];
		picker.add(shade);

		var pages:Int = Math.ceil(library.names.length / PER_PAGE);
		var title:FlxText = text(20, 20, FlxG.width, 28);
		title.text = (swapping ? 'SWAP TO' : 'ADD PART') + '  -  page ${page + 1}/$pages   (tap the top right to turn the page, top left to close)';
		picker.add(title);

		for (i in 0...PER_PAGE)
		{
			var index:Int = page * PER_PAGE + i;
			if(index >= library.names.length) break;
			var part:Part = library.parts.get(library.names[index]);
			var sprite:PartSprite = new PartSprite();
			sprite.cameras = [camUI];
			sprite.setPart(part);
			var fit:Float = Math.min(1, Math.min(140 / part.w, 140 / part.h));
			sprite.m = {a: fit, b: 0, c: 0, d: fit,
				tx: (i % 8) * 160 + 80 - part.w * fit / 2, ty: 100 + Std.int(i / 8) * 150 + 75 - part.h * fit / 2};
			picker.add(sprite);
			pickerParts.push(sprite);
		}
	}

	function updatePicker(x:Float, y:Float):Void
	{
		if(controls.BACK)
		{
			closePicker();
			return;
		}
		if(!FlxG.mouse.justPressed) return;

		if(y < 90)
		{
			if(x < FlxG.width / 2) closePicker();
			else
			{
				page = (page + 1) % Math.ceil(library.names.length / PER_PAGE);
				fillPicker();
			}
			return;
		}

		var index:Int = page * PER_PAGE + Std.int((y - 100) / 150) * 8 + Std.int(x / 160);
		if(y < 100 || y >= 700 || index >= library.names.length) return;
		pickPart(library.names[index]);
		closePicker();
	}

	function pickPart(name:String):Void
	{
		if(swapping)
		{
			change(function(k) k.part = name);
			return;
		}
		remember();
		anim.layers.push({name: 'part $name', px: 0.5, py: 0.5, keys: [
			{f: 0, part: name, x: 0, y: 0, sx: 1, sy: 1, angle: 0, skew: 0, alpha: 1, visible: true, tween: true}
		]});
		layer = anim.layers.length - 1;
	}

	// ---- input ----

	function press(x:Float, y:Float):Void
	{
		for (button in buttons)
			if(x >= button.bg.x && x < button.bg.x + button.bg.width && y >= button.bg.y && y < button.bg.y + button.bg.height)
			{
				var wasAsking:Bool = askedToLeave;
				button.action();
				if(wasAsking) askedToLeave = false;
				return;
			}

		if(y >= 650)
		{
			scrubbing = true;
			playTime = -1;
			return;
		}
		if(y < 190 || playTime >= 0) return;

		var worldX:Float = toWorldX(x);
		var worldY:Float = toWorldY(y);
		if(TOOLS[tool] == 'PIVOT')
		{
			setPivot(worldX, worldY);
			return;
		}

		if(TOOLS[tool] == 'MOVE') // tapping a part selects it
		{
			var i:Int = anim.layers.length;
			while (--i >= 0)
				if(i < puppet.members.length && puppet.members[i].contains(worldX, worldY))
				{
					layer = i;
					break;
				}
		}
		dragging = selected() != null;
		dragSaved = false;
	}

	function toWorldX(x:Float):Float
		return (x - FlxG.width / 2) / camGame.zoom;

	function toWorldY(y:Float):Float
		return (y - FlxG.height / 2) / camGame.zoom;

	// moves the rotation point without moving the part
	function setPivot(x:Float, y:Float):Void
	{
		var current:PartLayer = selected();
		if(current == null) return;
		var key:PartKey = PartAnim.sample(current, frame);
		var part:Part = key != null && library != null ? library.parts.get(key.part) : null;
		if(part == null) return;

		var m:PartMatrix = PartAnim.matrix(key, current.px, current.py, part.w, part.h);
		var det:Float = m.a * m.d - m.b * m.c;
		if(Math.abs(det) < 0.0001) return;
		var px:Float = (m.d * (x - m.tx) - m.c * (y - m.ty)) / det / part.w;
		var py:Float = (m.a * (y - m.ty) - m.b * (x - m.tx)) / det / part.h;

		remember();
		for (other in current.keys)
		{
			var size:Part = library.parts.get(other.part);
			if(size == null) continue;
			var o:PartMatrix = PartAnim.matrix(other, current.px, current.py, size.w, size.h);
			other.x = o.tx + o.a * px * size.w + o.c * py * size.h;
			other.y = o.ty + o.b * px * size.w + o.d * py * size.h;
		}
		current.px = px;
		current.py = py;
	}

	function drag(dx:Float, dy:Float):Void
	{
		if(!dragSaved)
		{
			remember();
			dragSaved = true;
		}
		var key:PartKey = keyHere();
		var grow:Float = 1 + (dx - dy) * 0.005;
		switch(TOOLS[tool])
		{
			case 'MOVE':
				key.x += dx / camGame.zoom;
				key.y += dy / camGame.zoom;
			case 'ROTATE':
				key.angle = PartAnim.wrap(key.angle + dx * 0.5);
			case 'SIZE':
				key.sx *= grow;
				key.sy *= grow;
			case 'STRETCH':
				key.sx *= 1 + dx * 0.005;
				key.sy *= 1 - dy * 0.005;
			case 'SKEW':
				key.skew = PartAnim.wrap(key.skew + dx * 0.3);
			case 'FADE':
				key.alpha = Math.max(0, Math.min(1, key.alpha + dx * 0.004));
		}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		var position = FlxG.mouse.getScreenPosition(camUI);
		var x:Float = position.x;
		var y:Float = position.y;
		position.put();

		if(picker.length > 0) updatePicker(x, y);
		else
		{
			if(FlxG.mouse.justPressed)
			{
				lastX = x;
				lastY = y;
				press(x, y);
			}
			if(!FlxG.mouse.pressed) dragging = scrubbing = false;

			if(scrubbing)
				frame = Std.int(Math.max(0, Math.min(anim.length - 1, Math.floor((x - 90) / (FlxG.width - 180) * anim.length))));
			if(dragging && (x != lastX || y != lastY))
			{
				drag(x - lastX, y - lastY);
				lastX = x;
				lastY = y;
			}
			if(controls.BACK) leave();
		}

		if(playTime >= 0)
		{
			playTime += elapsed;
			frame = Std.int(playTime * anim.fps) % anim.length;
		}
		refresh();
	}

	function refresh():Void
	{
		if(library != null) puppet.showFrame(frame);
		var current:PartLayer = selected();
		var key:PartKey = current != null ? PartAnim.sample(current, frame) : null;

		// dim the other parts a little so the selected one stands out
		for (i in 0...puppet.members.length)
			puppet.members[i].color = (i == layer || playTime >= 0) ? FlxColor.WHITE : 0xFFB0B0B0;

		pivotDot.visible = key != null && playTime < 0;
		if(key != null) pivotDot.setPosition(key.x - 6, key.y - 6);

		var step:Float = (FlxG.width - 180) / anim.length;
		playhead.x = 90 + frame * step;

		keyMarks.forEachExists(function(mark) mark.kill());
		if(current != null)
			for (k in current.keys)
			{
				if(k.f >= anim.length) continue;
				var mark:FlxSprite = keyMarks.recycle(FlxSprite, function() return new FlxSprite().makeGraphic(8, 20));
				mark.cameras = [camUI];
				mark.setPosition(90 + k.f * step, 672);
				mark.color = k.tween ? 0xFF33FF88 : 0xFF33CCFF;
			}

		var layerText:String = current == null ? 'none' : '${layer + 1}/${anim.layers.length} ${current.name}';
		var keyText:String = key == null ? '' : (key.tween ? ' | tween' : ' | hold') + (key.visible ? '' : ' | hidden');
		info.text = '${library != null ? library.name : "-"} / $animName${unsaved ? "*" : ""} | TOOL: ${TOOLS[tool]} | layer $layerText$keyText\n'
			+ 'frame ${frame + 1}/${anim.length} @ ${anim.fps}fps   $message';
	}
}
