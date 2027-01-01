package com.vibecode.engine;

import android.media.Image;
import android.media.MediaCodec;
import android.media.MediaCodecInfo;
import android.media.MediaFormat;
import android.media.MediaMuxer;
import android.util.Log;

import java.nio.ByteBuffer;

/** Experimental H.264 (video only) encoder for VibeCode Engine. Needs Android 5.0+. */
public class VideoEncoder {
    private static MediaCodec codec;
    private static MediaMuxer muxer;
    private static int width, height, fps, track;
    private static long frames;
    private static boolean muxing;

    public static boolean start(String path, int w, int h, int frameRate) {
        try {
            width = w;
            height = h;
            fps = frameRate;
            frames = 0;
            muxing = false;

            MediaFormat format = MediaFormat.createVideoFormat("video/avc", w, h);
            format.setInteger(MediaFormat.KEY_COLOR_FORMAT,
                    MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible);
            format.setInteger(MediaFormat.KEY_BIT_RATE, w * h * 6);
            format.setInteger(MediaFormat.KEY_FRAME_RATE, frameRate);
            format.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1);

            codec = MediaCodec.createEncoderByType("video/avc");
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE);
            codec.start();
            muxer = new MediaMuxer(path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);
            return true;
        } catch (Exception e) {
            Log.e("VibeCode", "Encoder start failed", e);
            release();
            return false;
        }
    }

    public static boolean addFrame(byte[] rgba, int srcW, int srcH) {
        try {
            int index = codec.dequeueInputBuffer(1000000);
            if (index < 0) return false;

            Image image = codec.getInputImage(index);
            fill(image, rgba, srcW, srcH);
            codec.queueInputBuffer(index, 0, width * height * 3 / 2, frames * 1000000L / fps, 0);
            frames++;
            drain(false);
            return true;
        } catch (Exception e) {
            Log.e("VibeCode", "Encoding failed", e);
            return false;
        }
    }

    public static void stop() {
        try {
            int index = codec.dequeueInputBuffer(1000000);
            if (index >= 0) {
                codec.queueInputBuffer(index, 0, 0, frames * 1000000L / fps,
                        MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                drain(true);
            }
        } catch (Exception e) {
            Log.e("VibeCode", "Encoder stop failed", e);
        }
        release();
    }

    // Scales (nearest pixel) and converts RGBA to YUV 4:2:0 (BT.601).
    private static void fill(Image image, byte[] rgba, int srcW, int srcH) {
        Image.Plane[] planes = image.getPlanes();
        ByteBuffer y = planes[0].getBuffer(), u = planes[1].getBuffer(), v = planes[2].getBuffer();
        for (int row = 0; row < height; row++) {
            int srcRow = row * srcH / height * srcW;
            for (int col = 0; col < width; col++) {
                int i = (srcRow + col * srcW / width) * 4;
                int r = rgba[i] & 255, g = rgba[i + 1] & 255, b = rgba[i + 2] & 255;
                y.put(row * planes[0].getRowStride() + col * planes[0].getPixelStride(),
                        (byte) (((66 * r + 129 * g + 25 * b + 128) >> 8) + 16));
                if ((row & 1) == 0 && (col & 1) == 0) {
                    u.put(row / 2 * planes[1].getRowStride() + col / 2 * planes[1].getPixelStride(),
                            (byte) (((-38 * r - 74 * g + 112 * b + 128) >> 8) + 128));
                    v.put(row / 2 * planes[2].getRowStride() + col / 2 * planes[2].getPixelStride(),
                            (byte) (((112 * r - 94 * g - 18 * b + 128) >> 8) + 128));
                }
            }
        }
    }

    private static void drain(boolean end) {
        MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
        int waits = 0;
        while (true) {
            int index = codec.dequeueOutputBuffer(info, end ? 10000 : 0);
            if (index == MediaCodec.INFO_TRY_AGAIN_LATER) {
                if (!end || ++waits > 200) return;
            } else if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                track = muxer.addTrack(codec.getOutputFormat());
                muxer.start();
                muxing = true;
            } else if (index >= 0) {
                ByteBuffer data = codec.getOutputBuffer(index);
                if ((info.flags & MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0 && info.size > 0 && muxing) {
                    muxer.writeSampleData(track, data, info);
                }
                codec.releaseOutputBuffer(index, false);
                if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) return;
            }
        }
    }

    private static void release() {
        try {
            if (codec != null) codec.release();
        } catch (Exception e) {
            Log.e("VibeCode", "Codec release failed", e);
        }
        try {
            if (muxer != null) {
                if (muxing) muxer.stop();
                muxer.release();
            }
        } catch (Exception e) {
            Log.e("VibeCode", "Muxer release failed", e);
        }
        codec = null;
        muxer = null;
        muxing = false;
    }
}
