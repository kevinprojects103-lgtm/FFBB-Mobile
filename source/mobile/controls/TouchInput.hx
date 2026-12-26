package mobile.controls;

import flixel.FlxG;

/**
 * Anything on screen that can answer "is this direction / button being touched?".
 */
interface ITouchSource
{
	public function touchPressed(id:Int):Bool;
	public function touchJustPressed(id:Int):Bool;
	public function touchJustReleased(id:Int):Bool;
	public function setTouchActive(active:Bool):Void;
}

/**
 * Feeds the touch controls into the game's `Controls`.
 *
 * Sources are kept in a stack: only the newest one is read and shown, so a
 * substate (pause, game over, options) takes over from the screen below it and
 * gives control back when it is destroyed.
 */
class TouchInput
{
	// same order as note data: left, down, up, right
	public static inline var LEFT:Int = 0;
	public static inline var DOWN:Int = 1;
	public static inline var UP:Int = 2;
	public static inline var RIGHT:Int = 3;
	public static inline var ACCEPT:Int = 4;
	public static inline var BACK:Int = 5;

	static var sources:Array<ITouchSource> = [];
	static var hooked:Bool = false;

	public static function push(source:ITouchSource):Void
	{
		if (!hooked)
		{
			// drops anything a screen created but never destroyed
			FlxG.signals.preStateSwitch.add(function()
			{
				sources = [];
			});
			hooked = true;
		}

		remove(source);

		if (sources.length > 0)
			sources[sources.length - 1].setTouchActive(false);

		sources.push(source);
	}

	public static function remove(source:ITouchSource):Void
	{
		var wasTop:Bool = sources.length > 0 && sources[sources.length - 1] == source;

		if (sources.remove(source) && wasTop && sources.length > 0)
			sources[sources.length - 1].setTouchActive(true);
	}

	public static function pressed(id:Int):Bool
		return sources.length > 0 && sources[sources.length - 1].touchPressed(id);

	public static function justPressed(id:Int):Bool
		return sources.length > 0 && sources[sources.length - 1].touchJustPressed(id);

	public static function justReleased(id:Int):Bool
		return sources.length > 0 && sources[sources.length - 1].touchJustReleased(id);
}
