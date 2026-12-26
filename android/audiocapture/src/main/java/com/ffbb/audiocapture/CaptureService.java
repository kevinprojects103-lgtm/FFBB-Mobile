package com.ffbb.audiocapture;

import android.annotation.TargetApi;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.ContentResolver;
import android.content.ContentValues;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.media.AudioAttributes;
import android.media.AudioFormat;
import android.media.AudioPlaybackCaptureConfiguration;
import android.media.AudioRecord;
import android.media.projection.MediaProjection;
import android.media.projection.MediaProjectionManager;
import android.net.Uri;
import android.os.Environment;
import android.os.IBinder;
import android.os.Process;
import android.provider.MediaStore;
import android.util.Log;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.io.RandomAccessFile;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

/**
 * Records what this app plays into a WAV file and saves it to Music/FFBB.
 * Only started by CaptureActivity, on Android 10 or newer.
 */
@TargetApi(29)
public class CaptureService extends Service {

	static final String EXTRA_CODE = "code";
	static final String EXTRA_DATA = "data";
	private static final String ACTION_STOP = "com.ffbb.audiocapture.STOP";
	private static final String CHANNEL = "ffbb_audio_capture";
	private static final int NOTIFICATION = 7301;

	private static final int SAMPLE_RATE = 44100;
	private static final int CHANNELS = 2;
	private static final int HEADER_SIZE = 44;
	// about 30 minutes, so a forgotten recording cannot fill the phone
	private static final long MAX_BYTES = 30L * 60 * SAMPLE_RATE * CHANNELS * 2;

	private static volatile boolean recording = false;
	private static volatile boolean stopRequested = false;

	private MediaProjection projection;
	private AudioRecord recorder;

	static boolean isRecording() {
		return recording;
	}

	/** The recording thread notices this, saves the file and stops the service. */
	static void requestStop() {
		stopRequested = true;
	}

	@Override
	public IBinder onBind(Intent intent) {
		return null;
	}

	@Override
	public int onStartCommand(Intent intent, int flags, int startId) {
		if (intent == null || ACTION_STOP.equals(intent.getAction())) {
			requestStop();
			if (!recording)
				stopSelf();
			return START_NOT_STICKY;
		}

		if (recording)
			return START_NOT_STICKY;

		try {
			// Android requires the foreground service before using the projection
			showNotification();
			startCapture(intent.getIntExtra(EXTRA_CODE, 0), (Intent) intent.getParcelableExtra(EXTRA_DATA));
		} catch (Throwable error) {
			Log.e(AudioCapture.TAG, "could not start capturing", error);
			AudioCapture.toast(this, "Could not record audio on this device");
			release();
			stopSelf();
		}

		return START_NOT_STICKY;
	}

	private void showNotification() {
		NotificationManager manager = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
		manager.createNotificationChannel(new NotificationChannel(CHANNEL, "Audio recording", NotificationManager.IMPORTANCE_LOW));

		Intent stop = new Intent(this, CaptureService.class).setAction(ACTION_STOP);
		PendingIntent stopAction = PendingIntent.getService(this, 0, stop,
				PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

		Notification notification = new Notification.Builder(this, CHANNEL)
				.setSmallIcon(android.R.drawable.ic_btn_speak_now)
				.setContentTitle("Recording game audio")
				.setContentText("Saved to Music/FFBB when you stop")
				.setOngoing(true)
				.addAction(android.R.drawable.ic_media_pause, "Stop", stopAction)
				.build();

		startForeground(NOTIFICATION, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION);
	}

	private void startCapture(int resultCode, Intent data) {
		MediaProjectionManager manager = (MediaProjectionManager) getSystemService(Context.MEDIA_PROJECTION_SERVICE);
		projection = manager.getMediaProjection(resultCode, data);

		projection.registerCallback(new MediaProjection.Callback() {
			@Override
			public void onStop() {
				requestStop();
			}
		}, null);

		AudioPlaybackCaptureConfiguration config = new AudioPlaybackCaptureConfiguration.Builder(projection)
				.addMatchingUid(Process.myUid())
				.addMatchingUsage(AudioAttributes.USAGE_MEDIA)
				.addMatchingUsage(AudioAttributes.USAGE_GAME)
				.addMatchingUsage(AudioAttributes.USAGE_UNKNOWN)
				.build();

		AudioFormat format = new AudioFormat.Builder()
				.setEncoding(AudioFormat.ENCODING_PCM_16BIT)
				.setSampleRate(SAMPLE_RATE)
				.setChannelMask(AudioFormat.CHANNEL_IN_STEREO)
				.build();

		int minimum = AudioRecord.getMinBufferSize(SAMPLE_RATE, AudioFormat.CHANNEL_IN_STEREO, AudioFormat.ENCODING_PCM_16BIT);
		final int bufferSize = Math.max(minimum * 2, 32 * 1024);

		recorder = new AudioRecord.Builder()
				.setAudioFormat(format)
				.setBufferSizeInBytes(bufferSize)
				.setAudioPlaybackCaptureConfig(config)
				.build();

		recorder.startRecording();
		if (recorder.getRecordingState() != AudioRecord.RECORDSTATE_RECORDING)
			throw new IllegalStateException("AudioRecord did not start");

		recording = true;
		stopRequested = false;

		new Thread(new Runnable() {
			@Override
			public void run() {
				capture(bufferSize);
			}
		}, "ffbb-audio-capture").start();

		AudioCapture.toast(this, "Recording game audio");
	}

	private void capture(int bufferSize) {
		File temp = new File(getCacheDir(), "capture.wav");

		try {
			long written = 0;
			byte[] buffer = new byte[bufferSize / 4];

			try (FileOutputStream out = new FileOutputStream(temp)) {
				out.write(new byte[HEADER_SIZE]);

				while (!stopRequested && written < MAX_BYTES) {
					int read = recorder.read(buffer, 0, buffer.length);
					if (read < 0)
						break;

					out.write(buffer, 0, read);
					written += read;
				}
			}

			writeHeader(temp, written);

			if (written > 0)
				save(temp);
		} catch (Throwable error) {
			Log.e(AudioCapture.TAG, "recording failed", error);
			AudioCapture.toast(this, "The recording failed");
		} finally {
			temp.delete();
			release();
			stopForeground(true);
			stopSelf();
		}
	}

	private static void writeHeader(File file, long dataSize) throws IOException {
		ByteBuffer header = ByteBuffer.allocate(HEADER_SIZE).order(ByteOrder.LITTLE_ENDIAN);
		header.put("RIFF".getBytes("US-ASCII"));
		header.putInt((int) (dataSize + HEADER_SIZE - 8));
		header.put("WAVE".getBytes("US-ASCII"));
		header.put("fmt ".getBytes("US-ASCII"));
		header.putInt(16);
		header.putShort((short) 1); // PCM
		header.putShort((short) CHANNELS);
		header.putInt(SAMPLE_RATE);
		header.putInt(SAMPLE_RATE * CHANNELS * 2);
		header.putShort((short) (CHANNELS * 2));
		header.putShort((short) 16);
		header.put("data".getBytes("US-ASCII"));
		header.putInt((int) dataSize);

		try (RandomAccessFile out = new RandomAccessFile(file, "rw")) {
			out.write(header.array());
		}
	}

	private void save(File temp) throws IOException {
		String name = "ffbb_" + new SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(new Date()) + ".wav";

		ContentValues values = new ContentValues();
		values.put(MediaStore.Audio.Media.DISPLAY_NAME, name);
		values.put(MediaStore.Audio.Media.MIME_TYPE, "audio/x-wav");
		values.put(MediaStore.Audio.Media.RELATIVE_PATH, Environment.DIRECTORY_MUSIC + "/FFBB");
		values.put(MediaStore.Audio.Media.IS_PENDING, 1);

		ContentResolver resolver = getContentResolver();
		Uri item = resolver.insert(MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY), values);
		if (item == null)
			throw new IOException("MediaStore refused the file");

		try (InputStream in = new FileInputStream(temp); OutputStream out = resolver.openOutputStream(item)) {
			byte[] buffer = new byte[64 * 1024];
			int read;
			while ((read = in.read(buffer)) != -1)
				out.write(buffer, 0, read);
		}

		values.clear();
		values.put(MediaStore.Audio.Media.IS_PENDING, 0);
		resolver.update(item, values, null, null);

		AudioCapture.toast(this, "Saved to Music/FFBB/" + name);
	}

	private void release() {
		recording = false;

		try {
			if (recorder != null)
				recorder.release();
		} catch (Throwable error) {
			Log.w(AudioCapture.TAG, "release recorder", error);
		}
		recorder = null;

		try {
			if (projection != null)
				projection.stop();
		} catch (Throwable error) {
			Log.w(AudioCapture.TAG, "stop projection", error);
		}
		projection = null;
	}

	@Override
	public void onDestroy() {
		requestStop();
		super.onDestroy();
	}
}
