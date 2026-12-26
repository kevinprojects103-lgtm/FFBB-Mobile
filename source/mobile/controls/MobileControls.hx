package mobile.controls;

import flixel.FlxG;
import flixel.group.FlxSpriteGroup;
import mobile.controls.FlxVirtualPad;
import mobile.controls.TouchInput;

enum abstract ControlMode(Int) from Int to Int
{
	var PAD_RIGHT = 0;
	var PAD_LEFT = 1;
	var PAD_CUSTOM = 2;
	var PAD_DUO = 3;
	var HITBOX = 4;
	var KEYBOARD = 5;
}

/**
 * The gameplay touch controls (port of `AndroidControls`): the layout chosen by
 * the player plus the pause button.
 */
class MobileControls extends FlxSpriteGroup implements ITouchSource
{
	public static var modeNames:Array<String> = ['Pad Right', 'Pad Left', 'Pad Custom', 'Pad Duo', 'Hitbox', 'Keyboard'];

	public var virtualPad(default, null):FlxVirtualPad;
	public var hitbox(default, null):FlxHitbox;
	public var pauseButton(default, null):PauseButton;

	public function new()
	{
		super();

		scrollFactor.set();
		pauseButton = new PauseButton();

		switch (getMode())
		{
			case PAD_RIGHT:
				virtualPad = new FlxVirtualPad(RIGHT_FULL, NONE);
			case PAD_LEFT:
				virtualPad = new FlxVirtualPad(LEFT_FULL, NONE);
			case PAD_CUSTOM:
				virtualPad = new FlxVirtualPad(RIGHT_FULL, NONE);
				loadCustom(virtualPad);
			case PAD_DUO:
				virtualPad = new FlxVirtualPad(BOTH_FULL, NONE);
			case HITBOX:
				hitbox = new FlxHitbox();
				hitbox.ignoreAreas.push(pauseButton.area());
			default: // keyboard or gamepad only
		}

		if (virtualPad != null)
			add(virtualPad);
		if (hitbox != null)
			add(hitbox);
		add(pauseButton);

		TouchInput.push(this);
	}

	public function touchPressed(id:Int):Bool
		return (hitbox != null && hitbox.touchPressed(id)) || (virtualPad != null && virtualPad.touchPressed(id));

	public function touchJustPressed(id:Int):Bool
		return (hitbox != null && hitbox.touchJustPressed(id)) || (virtualPad != null && virtualPad.touchJustPressed(id));

	public function touchJustReleased(id:Int):Bool
		return (hitbox != null && hitbox.touchJustReleased(id)) || (virtualPad != null && virtualPad.touchJustReleased(id));

	public function setTouchActive(on:Bool):Void
	{
		visible = on;

		if (hitbox != null)
			hitbox.setTouchActive(on);
	}

	override public function destroy():Void
	{
		TouchInput.remove(this);

		super.destroy();
	}

	public static function getMode():ControlMode
	{
		var saved:Dynamic = FlxG.save.data.mobileControlsMode;

		if (saved == null)
			return HITBOX;

		var mode:Int = saved;
		return mode;
	}

	public static function setMode(mode:ControlMode):Void
	{
		var value:Int = mode;
		FlxG.save.data.mobileControlsMode = value;
		FlxG.save.flush();
	}

	static function customButtons(pad:FlxVirtualPad):Array<FlxButton>
		return [pad.buttonUp, pad.buttonLeft, pad.buttonRight, pad.buttonDown];

	public static function saveCustom(pad:FlxVirtualPad):Void
	{
		var positions:Array<Array<Float>> = [];

		for (button in customButtons(pad))
			positions.push([button.x, button.y]);

		FlxG.save.data.mobileButtons = positions;
		FlxG.save.flush();
	}

	public static function loadCustom(pad:FlxVirtualPad):Void
	{
		var positions:Array<Array<Float>> = FlxG.save.data.mobileButtons;

		if (positions == null || positions.length < 4)
			return;

		var buttons:Array<FlxButton> = customButtons(pad);

		for (i in 0...4)
		{
			buttons[i].x = positions[i][0];
			buttons[i].y = positions[i][1];
		}
	}
}
