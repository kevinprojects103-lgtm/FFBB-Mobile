package mobile.controls;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import mobile.AudioRecorder;

/**
 * "Record audio" / "Stop recording" button. Only shown where Android can
 * capture the game's audio.
 */
class RecordButton extends FlxSpriteGroup
{
	static inline var WIDTH:Int = 300;
	static inline var HEIGHT:Int = 64;

	var box:FlxSprite;
	var label:FlxText;
	var recording:Bool = false;
	var pollTime:Float = 0;
	var point:FlxPoint = FlxPoint.get();

	public function new(x:Float, y:Float)
	{
		super(x, y);

		box = new FlxSprite().makeGraphic(WIDTH, HEIGHT, FlxColor.WHITE);
		add(box);

		label = new FlxText(0, 12, WIDTH, '');
		label.setFormat(Paths.font('sponge.otf'), 30, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		label.antialiasing = true;
		add(label);

		scrollFactor.set();
		visible = AudioRecorder.isAvailable();
		refresh();
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (!visible)
			return;

		// the permission dialogs answer later, so keep checking
		pollTime += elapsed;
		if (pollTime > 0.5)
		{
			pollTime = 0;
			refresh();
		}

		for (touch in FlxG.touches.list)
		{
			if (!touch.justPressed)
				continue;

			touch.getScreenPosition(camera, point);

			if (point.x >= x && point.x <= x + WIDTH && point.y >= y && point.y <= y + HEIGHT)
				AudioRecorder.toggle();
		}
	}

	function refresh():Void
	{
		recording = AudioRecorder.isRecording();
		label.text = recording ? 'STOP RECORDING' : 'RECORD AUDIO';
		box.color = recording ? 0xFFB00020 : 0xFF1C4E80;
	}

	override public function destroy():Void
	{
		point.put();

		super.destroy();
	}
}
