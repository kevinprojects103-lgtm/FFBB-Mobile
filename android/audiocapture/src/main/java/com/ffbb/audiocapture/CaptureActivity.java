package com.ffbb.audiocapture;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.media.projection.MediaProjectionManager;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;

/**
 * Invisible screen that asks for the two permissions Android requires:
 * record audio, then the "start capturing?" confirmation.
 */
public class CaptureActivity extends Activity {

	private static final int REQUEST_AUDIO = 1;
	private static final int REQUEST_CAPTURE = 2;

	@Override
	protected void onCreate(Bundle savedInstanceState) {
		super.onCreate(savedInstanceState);

		// recreated screens keep waiting for the answer of the first one
		if (savedInstanceState != null)
			return;

		if (Build.VERSION.SDK_INT < 29) {
			finish();
			return;
		}

		if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED)
			askForCapture();
		else
			requestPermissions(new String[] { Manifest.permission.RECORD_AUDIO }, REQUEST_AUDIO);
	}

	@Override
	public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
		if (requestCode != REQUEST_AUDIO)
			return;

		if (grantResults.length > 0 && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
			askForCapture();
		} else {
			AudioCapture.toast(this, "Permission denied, nothing will be recorded");
			finish();
		}
	}

	private void askForCapture() {
		try {
			MediaProjectionManager manager = (MediaProjectionManager) getSystemService(Context.MEDIA_PROJECTION_SERVICE);
			startActivityForResult(manager.createScreenCaptureIntent(), REQUEST_CAPTURE);
		} catch (Throwable error) {
			Log.e(AudioCapture.TAG, "capture request failed", error);
			AudioCapture.toast(this, "Audio recording is not available on this device");
			finish();
		}
	}

	@Override
	protected void onActivityResult(int requestCode, int resultCode, Intent data) {
		super.onActivityResult(requestCode, resultCode, data);

		if (requestCode == REQUEST_CAPTURE && resultCode == RESULT_OK && data != null) {
			try {
				Intent service = new Intent(this, CaptureService.class);
				service.putExtra(CaptureService.EXTRA_CODE, resultCode);
				service.putExtra(CaptureService.EXTRA_DATA, data);

				if (Build.VERSION.SDK_INT >= 26)
					startForegroundService(service);
				else
					startService(service);
			} catch (Throwable error) {
				Log.e(AudioCapture.TAG, "could not start the recording service", error);
				AudioCapture.toast(this, "Could not start recording");
			}
		}

		finish();
	}
}
