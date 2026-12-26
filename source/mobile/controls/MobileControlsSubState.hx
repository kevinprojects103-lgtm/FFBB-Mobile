package mobile.controls;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import meta.MusicBeat.MusicBeatSubState;
import mobile.controls.FlxVirtualPad;
import mobile.controls.MobileControls;
import mobile.controls.TouchInput;

/**
 * Touch settings screen (port of `AndroidControlsSubState`). It also edits the
 * audio offset, which the desktop game only allows with a keyboard.
 */
class MobileControlsSubState extends MusicBeatSubState implements ITouchSource
{
	var mode:ControlMode;
	var offset:Float = 0;

	var previewLayer:FlxGroup;
	var previewPad:FlxVirtualPad;
	var previewHitbox:FlxHitbox;

	var leftArrow:FlxSprite;
	var rightArrow:FlxSprite;
	var modeText:FlxText;
	var offsetText:FlxText;
	var hintText:FlxText;

	var minusButton:FlxSpriteGroup;
	var plusButton:FlxSpriteGroup;
	var resetButton:FlxSpriteGroup;
	var saveButton:FlxSpriteGroup;

	var dragging:FlxButton;
	var dragTouch:Int = 0;
	var holdTime:Float = 0;
	var openTime:Float = 0;
	var point:FlxPoint = FlxPoint.get();

	override public function create():Void
	{
		super.create();

		var background:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		background.alpha = 0.9;
		background.scrollFactor.set();
		add(background);

		previewLayer = new FlxGroup();
		add(previewLayer);

		makeText(24, 60, FlxColor.YELLOW).text = 'Touch Controls';
		modeText = makeText(134, 48, FlxColor.WHITE);
		offsetText = makeText(264, 36, FlxColor.WHITE);
		hintText = makeText(346, 28, FlxColor.WHITE);

		leftArrow = makeArrow(360, 'left');
		rightArrow = makeArrow(872, 'right');

		minusButton = makeButton(392, 250, 80, '-');
		plusButton = makeButton(808, 250, 80, '+');
		resetButton = makeButton(470, 400, 340, 'RESET BUTTONS');
		saveButton = makeButton(440, 500, 400, 'SAVE AND BACK');
		add(new RecordButton(20, 20));

		var savedOffset:Dynamic = Init.trueSettings.get('Offset');
		offset = Std.isOfType(savedOffset, Float) ? savedOffset : 0;
		changeOffset(0);

		mode = MobileControls.getMode();
		refreshPreview();

		TouchInput.push(this);
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		// ignore the input that opened this screen
		openTime += elapsed;
		if (openTime < 0.25)
			return;

		// Android back button (or ESC)
		if (controls.BACK)
		{
			saveAndClose();
			return;
		}

		var leftHeld:Bool = false;
		var rightHeld:Bool = false;

		for (touch in FlxG.touches.list)
		{
			touch.getScreenPosition(FlxG.camera, point);

			if (touch.pressed)
			{
				leftHeld = leftHeld || isOn(leftArrow);
				rightHeld = rightHeld || isOn(rightArrow);
			}

			if (touch.justPressed)
			{
				holdTime = 0;

				if (isOn(leftArrow))
					changeMode(-1);
				else if (isOn(rightArrow))
					changeMode(1);
				else if (isOn(minusButton))
					changeOffset(-1);
				else if (isOn(plusButton))
					changeOffset(1);
				else if (isOn(resetButton))
					resetCustom();
				else if (isOn(saveButton))
				{
					saveAndClose();
					return;
				}
				else if (mode == PAD_CUSTOM)
					startDrag(touch.touchPointID);
			}
			else if (touch.pressed && (isOn(minusButton) || isOn(plusButton)))
			{
				// hold to keep changing
				holdTime += elapsed;
				if (holdTime > 0.5)
				{
					changeOffset(isOn(minusButton) ? -1 : 1);
					holdTime = 0.44;
				}
			}

			if (dragging != null && touch.touchPointID == dragTouch)
			{
				if (touch.justReleased)
					dragging = null;
				else
				{
					dragging.x = FlxMath.bound(point.x - dragging.width / 2, 0, FlxG.width - dragging.width);
					dragging.y = FlxMath.bound(point.y - dragging.height / 2, 0, FlxG.height - dragging.height);
				}
			}
		}

		leftArrow.animation.play(leftHeld ? 'press' : 'idle');
		rightArrow.animation.play(rightHeld ? 'press' : 'idle');
	}

	function isOn(object:FlxSprite):Bool
		return object.visible && point.x >= object.x && point.x <= object.x + object.width && point.y >= object.y
			&& point.y <= object.y + object.height;

	function startDrag(id:Int):Void
	{
		for (button in [previewPad.buttonUp, previewPad.buttonDown, previewPad.buttonLeft, previewPad.buttonRight])
		{
			if (isOn(button))
			{
				dragging = button;
				dragTouch = id;
			}
		}
	}

	function changeMode(change:Int):Void
	{
		if (mode == PAD_CUSTOM)
			MobileControls.saveCustom(previewPad);

		var index:Int = mode;
		var count:Int = MobileControls.modeNames.length;
		mode = (index + change + count) % count;

		refreshPreview();
	}

	function changeOffset(change:Int):Void
	{
		offset += change;
		offsetText.text = 'Audio offset: ' + (Math.round(offset * 10) / 10) + ' ms';
	}

	function resetCustom():Void
	{
		FlxG.save.data.mobileButtons = null;
		FlxG.save.flush();
		refreshPreview();
	}

	function refreshPreview():Void
	{
		dragging = null;

		if (previewPad != null)
		{
			previewLayer.remove(previewPad, true);
			previewPad.destroy();
			previewPad = null;
		}

		if (previewHitbox != null)
		{
			previewLayer.remove(previewHitbox, true);
			previewHitbox.destroy();
			previewHitbox = null;
		}

		switch (mode)
		{
			case PAD_RIGHT:
				previewPad = new FlxVirtualPad(RIGHT_FULL, NONE);
			case PAD_LEFT:
				previewPad = new FlxVirtualPad(LEFT_FULL, NONE);
			case PAD_CUSTOM:
				previewPad = new FlxVirtualPad(RIGHT_FULL, NONE);
				MobileControls.loadCustom(previewPad);
			case PAD_DUO:
				previewPad = new FlxVirtualPad(BOTH_FULL, NONE);
			case HITBOX:
				previewHitbox = new FlxHitbox(0.2);
			default:
		}

		if (previewPad != null)
			previewLayer.add(previewPad);
		if (previewHitbox != null)
			previewLayer.add(previewHitbox);

		modeText.text = MobileControls.modeNames[mode];
		hintText.text = switch (mode)
		{
			case PAD_CUSTOM: 'Drag the buttons to move them';
			case KEYBOARD: 'No touch buttons (keyboard or controller)';
			default: '';
		}
		resetButton.visible = (mode == PAD_CUSTOM);
	}

	function saveAndClose():Void
	{
		if (mode == PAD_CUSTOM)
			MobileControls.saveCustom(previewPad);
		MobileControls.setMode(mode);

		Init.trueSettings.set('Offset', offset);
		Init.saveSettings();

		close();
	}

	function makeText(y:Float, size:Int, color:FlxColor):FlxText
	{
		var text:FlxText = new FlxText(0, y, FlxG.width, '');
		text.setFormat(Paths.font('sponge.otf'), size, color, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		text.antialiasing = true;
		add(text);
		return text;
	}

	function makeButton(x:Float, y:Float, width:Int, label:String):FlxSpriteGroup
	{
		var button:FlxSpriteGroup = new FlxSpriteGroup(x, y);
		button.add(new FlxSprite().makeGraphic(width, 72, 0xFF1C4E80));

		var text:FlxText = new FlxText(0, 12, width, label);
		text.setFormat(Paths.font('sponge.otf'), 36, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		text.antialiasing = true;
		button.add(text);

		add(button);
		return button;
	}

	function makeArrow(x:Float, direction:String):FlxSprite
	{
		var arrow:FlxSprite = new FlxSprite(x, 120);
		arrow.frames = FlxAtlasFrames.fromSparrow('assets/android/menu/arrows.png', 'assets/android/menu/arrows.xml');
		arrow.animation.addByPrefix('idle', 'arrow ' + direction);
		arrow.animation.addByPrefix('press', 'arrow push ' + direction);
		arrow.animation.play('idle');
		add(arrow);
		return arrow;
	}

	// this screen reads the fingers itself: it only hides the menu pad below
	public function touchPressed(id:Int):Bool
		return false;

	public function touchJustPressed(id:Int):Bool
		return false;

	public function touchJustReleased(id:Int):Bool
		return false;

	public function setTouchActive(on:Bool):Void {}

	override public function destroy():Void
	{
		TouchInput.remove(this);
		point.put();

		super.destroy();
	}
}
