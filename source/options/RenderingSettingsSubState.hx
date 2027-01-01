package options;

class RenderingSettingsSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Video Rendering';
		rpcTitle = 'Video Rendering Settings Menu'; //for Discord Rich Presence

		var option:Option = new Option('Render Video (Beta)',
			'Freeplay songs are played by botplay and saved as a video\nin the renders folder. No audio. Slower than real time.',
			'renderVideo',
			'bool');
		addOption(option);

		var option:Option = new Option('Half Resolution',
			'Renders at 360p instead of 720p. Faster, smaller file.',
			'renderHalfRes',
			'bool');
		addOption(option);

		super();
	}
}
