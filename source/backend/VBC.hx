package backend;

#if sys
import haxe.Json;
import haxe.io.Bytes;
import haxe.io.BytesInput;
import haxe.io.BytesOutput;
import haxe.zip.Compress;
import haxe.zip.Uncompress;

// VibeCode chart format (.vbc). Same layout as tools/json2vbc.py:
// "VBC1" + int32 raw size + zlib(payload)
// payload = int32 meta size + meta JSON + lanes + time deltas + sustains + types
// Times and sustains are stored in ticks of 0.1 ms.
class VBC
{
	public static function encode(song:Dynamic):Bytes
	{
		var lanes:BytesOutput = new BytesOutput();
		var times:BytesOutput = new BytesOutput();
		var sustains:BytesOutput = new BytesOutput();
		var kinds:BytesOutput = new BytesOutput();

		var types:Array<Dynamic> = [];
		var sections:Array<Dynamic> = [];
		var last:Int = 0;

		var songSections:Array<Dynamic> = cast song.notes;
		for (section in songSections)
		{
			var notes:Array<Dynamic> = cast section.sectionNotes;
			if(notes == null) notes = [];

			var info:Dynamic = Reflect.copy(section);
			Reflect.deleteField(info, 'sectionNotes');
			Reflect.setField(info, '__n', notes.length);
			sections.push(info);

			for (entry in notes)
			{
				var note:Array<Dynamic> = cast entry;
				var now:Int = Math.round((note[0] : Float) * 10);
				var delta:Int = now - last;
				last = now;

				writeVarint(lanes, Std.int(note[1]));
				writeVarint(times, (delta << 1) ^ (delta >> 31)); // zigzag

				var sustain:Float = (note.length > 2 && note[2] != null) ? note[2] : 0;
				writeVarint(sustains, Std.int(Math.max(0, Math.round(sustain * 10))));

				var kind:Dynamic = note.length > 3 ? note[3] : null;
				if(kind == null || kind == '') writeVarint(kinds, 0);
				else
				{
					var index:Int = types.indexOf(kind);
					if(index < 0) index = types.push(kind) - 1;
					writeVarint(kinds, index + 1);
				}
			}
		}

		var songCopy:Dynamic = Reflect.copy(song);
		Reflect.setField(songCopy, 'notes', sections);
		var meta:Bytes = Bytes.ofString(Json.stringify({song: songCopy, types: types}));

		var payload:BytesOutput = new BytesOutput();
		payload.writeInt32(meta.length);
		payload.write(meta);
		for (column in [lanes, times, sustains, kinds])
			payload.write(column.getBytes());
		var raw:Bytes = payload.getBytes();

		var out:BytesOutput = new BytesOutput();
		out.writeString('VBC1');
		out.writeInt32(raw.length);
		out.write(Compress.run(raw, 9));
		return out.getBytes();
	}

	public static function decode(data:Bytes):Dynamic
	{
		if(data.length < 8 || data.getString(0, 4) != 'VBC1')
			throw 'Not a VBC chart';

		var raw:Bytes = Uncompress.run(data.sub(8, data.length - 8));
		if(raw.length != data.getInt32(4))
			throw 'Damaged VBC chart';

		var input:BytesInput = new BytesInput(raw);
		var metaSize:Int = input.readInt32();
		var meta:Dynamic = Json.parse(input.read(metaSize).toString());
		var types:Array<Dynamic> = cast meta.types;
		var sections:Array<Dynamic> = cast meta.song.notes;

		var total:Int = 0;
		for (section in sections)
			total += Std.int(Reflect.field(section, '__n'));

		var lanes:Array<Int> = [for (i in 0...total) readVarint(input)];
		var times:Array<Float> = [];
		var last:Int = 0;
		for (i in 0...total)
		{
			var zigzag:Int = readVarint(input);
			last += (zigzag >>> 1) ^ -(zigzag & 1);
			times.push(last / 10);
		}
		var sustains:Array<Int> = [for (i in 0...total) readVarint(input)];

		var next:Int = 0;
		for (section in sections)
		{
			var notes:Array<Dynamic> = [];
			for (i in 0...Std.int(Reflect.field(section, '__n')))
			{
				var note:Array<Dynamic> = [times[next], lanes[next], sustains[next] / 10];
				var kind:Int = readVarint(input);
				if(kind > 0) note.push(types[kind - 1]);
				notes.push(note);
				next++;
			}
			Reflect.deleteField(section, '__n');
			Reflect.setField(section, 'sectionNotes', notes);
		}
		return meta.song;
	}

	static function writeVarint(out:BytesOutput, value:Int):Void
	{
		while (value >= 0x80)
		{
			out.writeByte((value & 0x7F) | 0x80);
			value >>>= 7;
		}
		out.writeByte(value);
	}

	static function readVarint(input:BytesInput):Int
	{
		var value:Int = 0;
		var shift:Int = 0;
		while (true)
		{
			var byte:Int = input.readByte();
			value |= (byte & 0x7F) << shift;
			if(byte < 0x80) break;
			shift += 7;
		}
		return value;
	}
}
#end
