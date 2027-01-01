package backend;

// On-device coach: simple rules over your timing and misses.
// It is not a language model and sends nothing online.
class AICoach
{
	static final LANES:Array<String> = ['LEFT', 'DOWN', 'UP', 'RIGHT'];

	var hits:Int = 0;
	var offsetSum:Float = 0;
	var misses:Array<Int> = [0, 0, 0, 0];

	public function new() {}

	// offset in ms: positive = early, negative = late
	public function addHit(offset:Float):Void
	{
		hits++;
		offsetSum += offset;
	}

	public function addMiss(lane:Int):Void
	{
		if(lane >= 0 && lane < misses.length) misses[lane]++;
	}

	public function tip():String
	{
		var total:Int = 0;
		var worst:Int = 0;
		for (i in 0...misses.length)
		{
			total += misses[i];
			if(misses[i] > misses[worst]) worst = i;
		}

		if(hits + total < 20) return 'Keep playing, I am still watching.';

		var lines:Array<String> = [];
		if(total >= 5 && misses[worst] >= total * 0.4)
			lines.push('Most misses: ${LANES[worst]} arrow.');

		if(hits > 0)
		{
			var average:Int = Math.round(offsetSum / hits);
			if(average > 20) lines.push('You hit about ${average}ms early.');
			else if(average < -20) lines.push('You hit about ${-average}ms late.');
		}

		if(total > (hits + total) * 0.15) lines.push('Try a lower scroll speed or Practice Mode.');
		if(lines.length == 0) lines.push(total == 0 ? 'Flawless so far!' : 'Solid timing, keep it up!');
		return lines.join('\n');
	}
}
