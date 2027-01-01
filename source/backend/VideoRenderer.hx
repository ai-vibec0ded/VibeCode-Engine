package backend;

import haxe.io.Bytes;

// Renders gameplay to a video file, one frame per game step. Video only, no audio.
// Desktop: pipes frames into FFmpeg (must be installed or next to the game).
// Android: uses the phone's H.264 encoder through java/com/vibecode/engine/VideoEncoder.java.
class VideoRenderer
{
	public static inline var FPS:Int = 60;

	public var failed(default, null):Bool = false;
	public var path(default, null):String;

	var halfRes:Bool;
	var width:Int = 0;
	var height:Int = 0;
	var frames:Int = 0;
	var running:Bool = false;
	var done:Bool = false;

	#if android
	var startMethod:Dynamic;
	var frameMethod:Dynamic;
	var stopMethod:Dynamic;
	#elseif desktop
	var process:sys.io.Process;
	#end

	public function new(name:String, halfRes:Bool)
	{
		this.halfRes = halfRes;
		var folder:String = Sys.getCwd() + 'renders/';
		path = folder + name + '-' + Std.int(Date.now().getTime() / 1000) + '.mp4';

		try
		{
			if(!sys.FileSystem.exists(folder)) sys.FileSystem.createDirectory(folder);
		}
		catch(e:haxe.Exception) fail(e.message);
	}

	// Saves the frame that is currently on screen
	public function captureFrame():Void
	{
		if(failed || done) return;

		try
		{
			var image = FlxG.stage.window.readPixels();
			if(image == null) return;

			if(!running) begin(image.width, image.height);
			else if(image.width != width || image.height != height) fail('The window size changed.');
			if(failed) return;

			var pixels:Bytes = image.getPixels(image.rect, lime.graphics.PixelFormat.RGBA32);

			#if android
			if(frameMethod(pixels.getData(), width, height) != true) fail('The encoder stopped.');
			#elseif desktop
			process.stdin.write(pixels);
			#end

			frames++;
		}
		catch(e:haxe.Exception) fail(e.message);
	}

	function begin(w:Int, h:Int):Void
	{
		width = w;
		height = h;

		// at most 720p, or half of that
		var outHeight:Int = Std.int(Math.min(h, 720));
		if(halfRes) outHeight = Std.int(outHeight / 2);
		var outWidth:Int = Std.int(outHeight * w / h);

		#if android
		outWidth -= outWidth % 16;
		outHeight -= outHeight % 16;

		var javaClass:String = 'com/vibecode/engine/VideoEncoder';
		startMethod = lime.system.JNI.createStaticMethod(javaClass, 'start', '(Ljava/lang/String;III)Z');
		frameMethod = lime.system.JNI.createStaticMethod(javaClass, 'addFrame', '([BII)Z');
		stopMethod = lime.system.JNI.createStaticMethod(javaClass, 'stop', '()V');

		running = startMethod(path, outWidth, outHeight, FPS) == true;
		if(!running) fail('This phone could not start the video encoder.');
		#elseif desktop
		outWidth -= outWidth % 2;
		outHeight -= outHeight % 2;

		process = new sys.io.Process('ffmpeg', ['-y', '-loglevel', 'quiet',
			'-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '${w}x$h', '-r', '$FPS', '-i', '-',
			'-vf', 'scale=$outWidth:$outHeight', '-c:v', 'libx264', '-preset', 'veryfast',
			'-pix_fmt', 'yuv420p', path]);
		running = true;
		#else
		fail('Video rendering is not supported on this platform.');
		#end
	}

	function fail(reason:String):Void
	{
		failed = true;
		close();
		report('Rendering failed', reason);
	}

	public function finish():Void
	{
		if(done || failed) return;
		close();
		if(!failed && frames > 0) report('Rendering done', 'Saved to $path');
	}

	function close():Void
	{
		done = true;
		if(!running) return;
		running = false;

		try
		{
			#if android
			stopMethod();
			#elseif desktop
			process.stdin.close();
			var code:Int = process.exitCode();
			process.close();
			if(code != 0 && !failed)
			{
				failed = true;
				report('Rendering failed', 'FFmpeg exited with code $code.');
			}
			#end
		}
		catch(e:haxe.Exception) trace(e.message);
	}

	function report(title:String, message:String):Void
	{
		trace('$title: $message');
		CoolUtil.showPopUp(message, title); // native dialog on Android
	}
}
