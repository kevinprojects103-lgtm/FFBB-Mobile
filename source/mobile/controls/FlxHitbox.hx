package mobile.controls;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import mobile.controls.TouchInput;

/**
 * Four full height lanes (left, down, up, right).
 *
 * Original hitbox by Saw (M.A. Jigsaw). The graphics are the original ones; the
 * input reads the fingers directly, so fast repeated notes with two fingers on
 * the same lane are not swallowed.
 */
class FlxHitbox extends FlxSpriteGroup implements ITouchSource
{
	static inline var PRESSED_ALPHA:Float = 0.6;

	/** how visible a lane is while nothing touches it */
	public var idleAlpha(default, null):Float;

	/** fingers that land inside one of these areas (game coordinates) never press a lane */
	public var ignoreAreas:Array<FlxRect> = [];

	var lanes:Array<FlxSprite> = [];
	var held:Array<Bool> = [false, false, false, false];
	var wasHit:Array<Bool> = [false, false, false, false];
	var wasLetGo:Array<Bool> = [false, false, false, false];
	var knownTouches:Array<Int> = [];
	var ignoredTouches:Array<Int> = [];
	var point:FlxPoint = FlxPoint.get();

	public function new(idle:Float = 0.00001)
	{
		super();

		idleAlpha = idle;
		scrollFactor.set();

		var names:Array<String> = ['left', 'down', 'up', 'right'];
		var colors:Array<Int> = [0xFFFF00FF, 0xFF00FFFF, 0xFF00FF00, 0xFFFF0000];

		for (i in 0...4)
		{
			var lane:FlxSprite = new FlxSprite(i * (FlxG.width / 4), 0);
			lane.loadGraphic(FlxGraphic.fromFrame(FlxAtlasFrames.fromSparrow('assets/android/hitbox.png', 'assets/android/hitbox.xml')
				.getByName(names[i])));
			lane.setGraphicSize(Std.int(FlxG.width / 4), FlxG.height);
			lane.updateHitbox();
			lane.color = colors[i];
			lane.alpha = idleAlpha;
			lanes.push(lane);
			add(lane);
		}
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (!visible)
			return;

		var down:Array<Bool> = [false, false, false, false];
		var tapped:Array<Bool> = [false, false, false, false];

		for (touch in FlxG.touches.list)
		{
			var id:Int = touch.touchPointID;
			// a very quick tap can start and end inside one frame
			var isNew:Bool = touch.justPressed || (touch.justReleased && !knownTouches.contains(id));

			touch.getScreenPosition(camera, point);

			if (isNew && isIgnored(point.x, point.y) && !ignoredTouches.contains(id))
				ignoredTouches.push(id);

			var ignored:Bool = ignoredTouches.contains(id);

			if (touch.justReleased)
			{
				knownTouches.remove(id);
				ignoredTouches.remove(id);
			}
			else if (!knownTouches.contains(id))
				knownTouches.push(id);

			if (ignored)
				continue;

			// fingers on the black bars beside the game count for the outer lanes
			var lane:Int = Std.int(FlxMath.bound(Math.floor(point.x / (FlxG.width / 4)), 0, 3));

			if (isNew)
				tapped[lane] = true;
			if (touch.pressed)
				down[lane] = true;
		}

		if (FlxG.touches.list.length == 0)
		{
			knownTouches = [];
			ignoredTouches = [];
		}

		for (i in 0...4)
		{
			wasHit[i] = tapped[i] || (down[i] && !held[i]);
			wasLetGo[i] = !down[i] && (held[i] || tapped[i]);
			held[i] = down[i];

			lanes[i].alpha = FlxMath.lerp(lanes[i].alpha, down[i] ? PRESSED_ALPHA : idleAlpha, Math.min(1, elapsed * (down[i] ? 25 : 10)));
		}
	}

	function isIgnored(px:Float, py:Float):Bool
	{
		for (area in ignoreAreas)
			if (px >= area.x && px <= area.right && py >= area.y && py <= area.bottom)
				return true;

		return false;
	}

	public function touchPressed(id:Int):Bool
		return id < 4 && held[id];

	public function touchJustPressed(id:Int):Bool
		return id < 4 && wasHit[id];

	public function touchJustReleased(id:Int):Bool
		return id < 4 && wasLetGo[id];

	public function setTouchActive(on:Bool):Void
	{
		visible = on;

		if (!on)
		{
			held = [false, false, false, false];
			wasHit = [false, false, false, false];
			wasLetGo = [false, false, false, false];
			knownTouches = [];
			ignoredTouches = [];

			for (lane in lanes)
				lane.alpha = idleAlpha;
		}
	}

	override public function destroy():Void
	{
		TouchInput.remove(this);
		point.put();

		super.destroy();
	}
}
