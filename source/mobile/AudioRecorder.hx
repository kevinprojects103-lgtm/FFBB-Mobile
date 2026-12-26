package mobile;

#if android
import lime.system.JNI;
#end

/**
 * Haxe side of `android/audiocapture`: records the game's own audio on
 * Android 10+. Every call does nothing on other platforms and versions.
 */
class AudioRecorder
{
	#if android
	static inline var JAVA_CLASS:String = 'com/ffbb/audiocapture/AudioCapture';

	static var supportedMethod:Dynamic;
	static var recordingMethod:Dynamic;
	static var toggleMethod:Dynamic;
	#end

	public static function isAvailable():Bool
	{
		#if android
		try
		{
			if (supportedMethod == null)
				supportedMethod = JNI.createStaticMethod(JAVA_CLASS, 'isSupported', '()Z');
			return supportedMethod();
		}
		catch (error:Dynamic)
		{
			trace('audio capture unavailable: ' + error);
		}
		#end

		return false;
	}

	public static function isRecording():Bool
	{
		#if android
		try
		{
			if (recordingMethod == null)
				recordingMethod = JNI.createStaticMethod(JAVA_CLASS, 'isRecording', '()Z');
			return recordingMethod();
		}
		catch (error:Dynamic)
		{
			trace('audio capture unavailable: ' + error);
		}
		#end

		return false;
	}

	/** starts a recording (Android asks the player first) or stops it */
	public static function toggle():Void
	{
		#if android
		try
		{
			if (toggleMethod == null)
				toggleMethod = JNI.createStaticMethod(JAVA_CLASS, 'toggle', '()V');
			toggleMethod();
		}
		catch (error:Dynamic)
		{
			trace('audio capture unavailable: ' + error);
		}
		#end
	}
}
