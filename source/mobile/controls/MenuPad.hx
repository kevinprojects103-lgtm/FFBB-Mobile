package mobile.controls;

import flixel.FlxCamera;
import flixel.FlxG;
import mobile.controls.FlxVirtualPad;
import mobile.controls.TouchInput;

/**
 * Virtual pad used to navigate menus. It draws on its own camera, so menu
 * zooms and scrolling do not move the buttons.
 */
class MenuPad extends FlxVirtualPad
{
	var padCamera:FlxCamera;

	public function new(dpad:FlxDPadMode, action:FlxActionMode)
	{
		super(dpad, action);

		// a finger left on the screen must not press buttons of the next menu
		setSwiping(false);

		padCamera = new FlxCamera();
		padCamera.bgColor.alpha = 0;
		FlxG.cameras.add(padCamera, false);
		cameras = [padCamera];

		TouchInput.push(this);
	}

	override public function destroy():Void
	{
		super.destroy();

		// a state switch already removes every camera
		if (padCamera != null && FlxG.cameras.list.indexOf(padCamera) != -1)
			FlxG.cameras.remove(padCamera);
		padCamera = null;
	}
}
