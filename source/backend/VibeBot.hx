package backend;

typedef BotIntent = {keys:Array<String>, openers:Array<String>, closers:Array<String>, bodies:Array<String>};

// Offline scripted chat bot, not a real AI. Replies are built from
// opener + body + closer, which gives 120,984 combinations.
class VibeBot
{
	static final OPENERS:Array<String> = [
		"Yo!",
		"Oh,",
		"Hey!",
		"Alright,",
		"Okay,",
		"Haha,",
		"Ooh,",
		"Well,",
		"Yeah,",
		"So,",
		"Aha!",
		"Cool,",
		"Nice,",
		"Hmm,",
		"Heh,",
		"Beep!",
		"Listen,",
		"Check it,",
		"Word,",
		"Sweet,",
		"Aww,",
		"Whoa!",
		"Right,",
		"Hiya!",
		"Honestly,",
		"Funny,",
		"Psst,",
		"Boom!",
		"Gotcha,",
		"Wow,",
	];
	static final CLOSERS:Array<String> = [
		"",
		"Ready for a song?",
		"What's up with you?",
		"Keep the beat!",
		"Tell me more.",
		"Let's vibe.",
		"Your turn.",
		"Skidoo bop!",
		"What do you think?",
		"Stay cool.",
		"Hit those arrows!",
		"Just saying.",
		"I'm all ears.",
		"Anyway, how are you?",
		"Rhythm never lies.",
		"Catch you on the beat.",
		"That's my take.",
		"Beep boop.",
		"Say something fun.",
		"Keep it rolling.",
		"No cap.",
		"The mic is yours.",
		"Vibe meter rising!",
		"Talk to me.",
		"One more round?",
		"Feel that bass?",
		"Let's go!",
		"Bop on.",
		"Stay on tempo.",
		"Your move, player.",
	];
	static final SOFT_OPENERS:Array<String> = [
		"Oh.",
		"I hear you.",
		"Hey.",
		"Okay.",
		"Thanks for telling me.",
		"That sounds hard.",
		"I'm sorry.",
		"Mm.",
	];
	static final SOFT_CLOSERS:Array<String> = [
		"Want to talk about it?",
		"I'm listening.",
		"Take your time.",
		"Talking to someone you trust can help too.",
		"Be gentle with yourself.",
		"What happened?",
		"A short break is okay.",
		"I hope today gets easier.",
	];

	// Never answered with a joke or a random line
	static final CRISIS_KEYS:Array<String> = ["suicide", "kill myself", "end my life", "want to die", "wanna die", "self harm", "hurt myself", "bunuh diri", "pengen mati", "ingin mati", "mau mati", "akhiri hidup"];
	static final CRISIS_REPLY:String = "I'm really glad you told me. I'm only a script and can't help enough with this. Please tell someone you trust right now, or call your local emergency number (112 in Indonesia). Kamu tidak harus sendirian: hubungi orang yang kamu percaya sekarang juga.";

	static final INTENTS:Array<BotIntent> = [
		{keys: ["sad", "tired", "lonely", "bad day", "sedih", "capek", "stress", "stressed", "angry", "upset"], openers: SOFT_OPENERS, closers: SOFT_CLOSERS,
		bodies: [
			"feelings like that are real.",
			"bad days can feel very long.",
			"you don't have to act fine here.",
			"I'm only a script, but I'm glad you said it.",
			"it's okay to slow down.",
			"that's a lot to carry.",
		]},
		{keys: ["hello", "hi", "hey", "yo", "halo", "hai", "sup"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"hello there!",
			"good to see you.",
			"welcome back to the stage.",
			"hi, player!",
			"nice to meet your message.",
			"you showed up right on beat.",
			"hello to you too.",
			"great to hear from you.",
			"the mic is warm and so am I.",
			"howdy, rhythm friend.",
			"hi! I was just humming.",
			"hello, superstar.",
		]},
		{keys: ["how are you", "how r u", "apa kabar", "hows it going"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"I'm running smoothly.",
			"my beats per minute are happy.",
			"no lag today, so I'm great.",
			"I'm feeling pretty funky.",
			"all my arrows are lined up.",
			"I'm good, thanks for asking.",
			"doing fine inside this engine.",
			"my code is vibing.",
			"I feel like a full combo.",
			"not bad for a pretend AI.",
			"I'm charged and ready.",
			"better now that you're here.",
		]},
		{keys: ["your name", "who are you", "what are you", "siapa kamu", "are you real", "are you ai", "are you an ai"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"I'm VibeBot, a scripted chat bot.",
			"call me VibeBot. I'm not a real AI.",
			"I'm VibeBot, made of prewritten lines.",
			"VibeBot here, living offline in this engine.",
			"I'm a pretend AI that mixes sentences.",
			"I'm VibeBot. No internet, just lines.",
			"just a little script called VibeBot.",
			"I'm VibeBot, your offline buddy in the menu.",
		]},
		{keys: ["bye", "goodbye", "see you", "dadah", "good night"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"see you next song.",
			"bye for now!",
			"take care, player.",
			"come back soon.",
			"I'll keep the stage warm.",
			"goodbye and good rhythm.",
			"catch you later.",
			"rest well.",
			"until the next beat drops.",
			"later, superstar.",
		]},
		{keys: ["thanks", "thank you", "thx", "makasih", "terima kasih"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"you're welcome.",
			"anytime!",
			"happy to help.",
			"no problem at all.",
			"glad I could do that.",
			"that's what I'm here for.",
			"my pleasure.",
			"don't mention it.",
			"you're very welcome.",
			"always.",
		]},
		{keys: ["good bot", "nice", "cool", "awesome", "great", "love you", "keren", "mantap"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"you're pretty awesome yourself.",
			"that made my circuits smile.",
			"aw, thank you!",
			"you have great taste.",
			"right back at you.",
			"I'll save that compliment.",
			"you just filled my vibe meter.",
			"that's very kind.",
			"you're the real star.",
			"I needed that.",
		]},
		{keys: ["stupid", "dumb", "bad bot", "you suck", "noob", "jelek", "bodoh"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"fair, I only know my script.",
			"ouch, that was a missed note.",
			"I'll try a better line next time.",
			"I can take it, I'm made of text.",
			"let's restart that verse.",
			"no hard feelings.",
			"maybe I was off beat.",
			"I'm still learning to sound smart.",
		]},
		{keys: ["fnf", "friday night", "funkin", "game", "main"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"rhythm games are the best.",
			"Friday nights are for funkin'.",
			"watch the arrows, not your fingers.",
			"practice mode is your friend.",
			"a full combo feels amazing.",
			"low-end phone? Try Potato Mode.",
			"fill the Vibe Meter with 25 hits.",
			"the AI Coach in the pause menu has tips.",
			"mods make this game endless.",
			"a calm hand hits more notes.",
		]},
		{keys: ["help", "what can you do", "tolong", "bantu"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"say hello, ask for a joke, or talk about songs.",
			"I can chat about the game, music and you.",
			"try asking for a tip or a joke.",
			"I answer greetings, questions about me and more.",
			"type anything and I'll do my best.",
			"ask about FNF, music or jokes.",
			"I'm good at small talk, not homework.",
			"try 'joke', 'song' or 'tip'.",
		]},
		{keys: ["tip", "tips", "how to play", "miss", "hard", "susah"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"lower the scroll speed and build up.",
			"use Practice Mode on tough parts.",
			"look at the center of the arrow line.",
			"check your note offset in the options.",
			"play short sessions and rest your hands.",
			"Potato Mode can help if the game stutters.",
			"try Downscroll and see which feels better.",
			"listen to the song, then follow the chart.",
		]},
		{keys: ["song", "music", "lagu", "musik", "sing"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"I like anything with a strong beat.",
			"Bopeebo is a classic warm-up.",
			"Dad Battle still hits hard.",
			"a good bassline fixes everything.",
			"I'd sing, but I only have text.",
			"what song are you playing today?",
			"fast songs make my letters jump.",
			"Fresh is a nice one to practice with.",
		]},
		{keys: ["joke", "funny", "lucu", "lelucon"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"why did the arrow go to school? To get more direction.",
			"my favorite key is the one that doesn't miss.",
			"I tried to dance, but I only have strings.",
			"why was the chart tired? Too many long notes.",
			"I told a rhythm joke, but the timing was off.",
			"what's a bot's favorite snack? Microchips.",
			"why did the singer bring a ladder? For the high notes.",
			"my phone joined a band. It had great ring.",
		]},
		{keys: ["haha", "lol", "wkwk", "hehe"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"glad you're laughing.",
			"that's a good sound.",
			"I'll take that as applause.",
			"laughter is a nice melody.",
			"heh, you got me too.",
			"keep smiling.",
		]},
		{keys: ["yes", "no", "ok", "iya", "gak", "nggak"], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"got it.",
			"noted.",
			"sounds fair.",
			"I'll go with that.",
			"understood.",
			"alright then.",
		]},
		{keys: [], openers: OPENERS, closers: CLOSERS,
		bodies: [
			"I don't have a line for that yet.",
			"that went past my script.",
			"interesting, say it another way?",
			"I'm not sure I follow.",
			"my offline brain is small.",
			"try asking about songs or jokes.",
			"I only understand some words.",
			"that's a new one for me.",
			"can you keep it simple?",
			"let's talk about music instead.",
		]},
	];

	var last:String = '';

	public function new() {}

	public function reply(message:String):String
	{
		var text:String = ' ' + ~/[^a-z0-9]+/g.replace(~/'/g.replace(message.toLowerCase(), ''), ' ') + ' ';

		for (key in CRISIS_KEYS)
			if(text.indexOf(' $key ') >= 0) return CRISIS_REPLY;

		// the last intent has no keywords and is the fallback
		var chosen:BotIntent = INTENTS[INTENTS.length - 1];
		var bestLength:Int = 0;
		for (intent in INTENTS)
			for (key in intent.keys)
				if(key.length > bestLength && text.indexOf(' $key ') >= 0)
				{
					chosen = intent;
					bestLength = key.length;
				}

		var answer:String = last;
		while (answer == last)
			answer = build(chosen);
		last = answer;
		return answer;
	}

	function build(intent:BotIntent):String
	{
		var body:String = pick(intent.bodies);
		var opener:String = pick(intent.openers);
		if(!StringTools.endsWith(opener, ',')) body = body.charAt(0).toUpperCase() + body.substr(1);
		return StringTools.trim('$opener $body ' + pick(intent.closers));
	}

	static inline function pick(list:Array<String>):String
		return list[Std.random(list.length)];
}
