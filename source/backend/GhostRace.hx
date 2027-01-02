package backend;

// Race your own best run: the score is sampled once per second of song time,
// and the run with the highest final score is kept as the ghost.
class GhostRace
{
	var key:String;
	var ghost:Array<Int>;
	var run:Array<Int> = [];

	public function new(key:String)
	{
		this.key = key;
		var saved:Map<String, Array<Int>> = FlxG.save.data.vibeGhost;
		if(saved != null) ghost = saved.get(key);
	}

	// Returns true when a new second was sampled, so the HUD only updates then
	public function record(time:Float, score:Int):Bool
	{
		var second:Int = Std.int(time / 1000);
		if(time < 0 || run.length > second) return false;
		while(run.length <= second) run.push(score);
		return true;
	}

	public function text():String
	{
		if(ghost == null || ghost.length == 0) return 'GHOST: finish the song\nto record one';
		if(run.length == 0) return 'GHOST: ready';

		var index:Int = Std.int(Math.min(run.length, ghost.length)) - 1;
		var difference:Int = run[run.length - 1] - ghost[index];
		return 'GHOST: ' + (difference >= 0 ? '+' : '') + difference;
	}

	public function isAhead():Bool
	{
		if(ghost == null || ghost.length == 0 || run.length == 0) return true;
		return run[run.length - 1] >= ghost[Std.int(Math.min(run.length, ghost.length)) - 1];
	}

	public function save(finalScore:Int):Void
	{
		if(ghost != null && ghost.length > 0 && finalScore <= ghost[ghost.length - 1]) return;

		run.push(finalScore);
		var saved:Map<String, Array<Int>> = FlxG.save.data.vibeGhost;
		if(saved == null) saved = new Map<String, Array<Int>>();
		saved.set(key, run);
		FlxG.save.data.vibeGhost = saved;
		FlxG.save.flush();
	}
}
