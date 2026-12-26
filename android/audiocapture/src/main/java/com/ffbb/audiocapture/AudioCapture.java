package com.ffbb.audiocapture;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.widget.Toast;

import org.haxe.extension.Extension;

/**
 * Entry point used from Haxe (see source/mobile/AudioRecorder.hx).
 * Every method is safe to call on any Android version.
 */
public final class AudioCapture {

	static final String TAG = "FFBBAudio";

	private AudioCapture() {
	}

	/** AudioPlaybackCapture exists since Android 10 (API 29). */
	public static boolean isSupported() {
		return Build.VERSION.SDK_INT >= 29;
	}

	public static boolean isRecording() {
		return CaptureService.isRecording();
	}

	/** Starts a recording (Android asks for permission first) or stops the running one. */
	public static void toggle() {
		final Activity activity = Extension.mainActivity;
		if (activity == null)
			return;

		activity.runOnUiThread(new Runnable() {
			@Override
			public void run() {
				try {
					if (!isSupported()) {
						toast(activity, "Audio recording needs Android 10 or newer");
					} else if (CaptureService.isRecording()) {
						CaptureService.requestStop();
					} else {
						activity.startActivity(new Intent(activity, CaptureActivity.class));
					}
				} catch (Throwable error) {
					Log.e(TAG, "toggle failed", error);
					toast(activity, "Audio recording is not available on this device");
				}
			}
		});
	}

	static void toast(Context context, final String message) {
		final Context app = context.getApplicationContext();

		new Handler(Looper.getMainLooper()).post(new Runnable() {
			@Override
			public void run() {
				Toast.makeText(app, message, Toast.LENGTH_LONG).show();
			}
		});
	}
}
