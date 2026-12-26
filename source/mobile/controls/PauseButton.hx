package mobile.controls;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import openfl.geom.Rectangle;

/**
 * Small pause button for the top right corner of the gameplay screen.
 */
class PauseButton extends FlxSprite
{
	static inline var SIZE:Int = 84;
	static inline var MARGIN:Int = 14;

	/** true on the frame a finger lands on the button */
	public var tapped(default, null):Bool = false;

	var point:FlxPoint = FlxPoint.get();

	public function new()
	{
		super(FlxG.width - SIZE - MARGIN, MARGIN);

		makeGraphic(SIZE, SIZE, 0x00000000, true);
		pixels.fillRect(new Rectangle(0, 0, SIZE, SIZE), 0x99000000);
		pixels.fillRect(new Rectangle(23, 20, 13, 44), 0xFFFFFFFF);
		pixels.fillRect(new Rectangle(48, 20, 13, 44), 0xFFFFFFFF);
		dirty = true;

		scrollFactor.set();
		alpha = 0.6;
	}

	/** the touchable area, a bit larger than what is drawn */
	public function area():FlxRect
		return FlxRect.get(x - MARGIN, y - MARGIN, SIZE + MARGIN * 2, SIZE + MARGIN * 2);

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		tapped = false;

		if (!visible)
			return;

		for (touch in FlxG.touches.list)
		{
			if (!touch.justPressed)
				continue;

			touch.getScreenPosition(camera, point);

			if (point.x >= x - MARGIN && point.x <= x + SIZE + MARGIN && point.y >= y - MARGIN && point.y <= y + SIZE + MARGIN)
				tapped = true;
		}
	}

	override public function destroy():Void
	{
		point.put();

		super.destroy();
	}
}
