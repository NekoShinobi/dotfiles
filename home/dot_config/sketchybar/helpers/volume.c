#include <CoreAudio/CoreAudio.h>
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <unistd.h>

static AudioObjectPropertyAddress property(AudioObjectPropertySelector selector,
                                           UInt32 element) {
    return (AudioObjectPropertyAddress){selector, kAudioObjectPropertyScopeOutput, element};
}

static bool readable(AudioDeviceID device, UInt32 element, Float32 *value) {
    AudioObjectPropertyAddress address = property(kAudioDevicePropertyVolumeScalar, element);
    UInt32 size = sizeof(*value);
    return AudioObjectGetPropertyData(device, &address, 0, NULL, &size, value) == noErr;
}

static bool writable(AudioDeviceID device, AudioObjectPropertyAddress address) {
    Boolean result = false;
    return AudioObjectIsPropertySettable(device, &address, &result) == noErr && result;
}

static bool read_mute(AudioDeviceID device) {
    for (UInt32 channel = 0; channel <= 2; channel++) {
        AudioObjectPropertyAddress address = property(kAudioDevicePropertyMute, channel);
        UInt32 muted = 0, size = sizeof(muted);
        if (AudioObjectGetPropertyData(device, &address, 0, NULL, &size, &muted) == noErr)
            return muted != 0;
    }
    return false;
}

static void set_mute(AudioDeviceID device, bool muted) {
    UInt32 value = muted;
    for (UInt32 channel = 0; channel <= 2; channel++) {
        AudioObjectPropertyAddress address = property(kAudioDevicePropertyMute, channel);
        if (writable(device, address))
            AudioObjectSetPropertyData(device, &address, 0, NULL, sizeof(value), &value);
    }
}

int main(int argc, char **argv) {
    if (argc < 2) return 2;
    bool get = strcmp(argv[1], "get") == 0;
    bool adjust = strcmp(argv[1], "adjust") == 0;
    bool set = strcmp(argv[1], "set") == 0;
    bool toggle = strcmp(argv[1], "toggle") == 0;
    if (!get && !adjust && !set && !toggle) return 2;
    long amount = 0;
    if (adjust || set) {
        if (argc < 3 || !argv[2][0]) return 2;
        char *end;
        errno = 0;
        amount = strtol(argv[2], &end, 10);
        if (errno || *end || amount < -100000 || amount > 100000) return 2;
        if (set && (argc != 4 || amount < 0 || amount > 100 ||
                    (strcmp(argv[3], "true") && strcmp(argv[3], "false")))) return 2;
    }

    AudioDeviceID device = kAudioObjectUnknown;
    UInt32 size = sizeof(device);
    AudioObjectPropertyAddress address = {kAudioHardwarePropertyDefaultOutputDevice,
        kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain};
    if (AudioObjectGetPropertyData(kAudioObjectSystemObject, &address, 0, NULL, &size, &device) != noErr ||
        device == kAudioObjectUnknown) return 1;

    UInt32 channels[8], count = 0;
    Float32 current = 0, value;
    if (readable(device, 0, &value)) {
        channels[count++] = 0;
        current = value;
    } else {
        for (UInt32 channel = 1; channel <= 8; channel++) {
            if (readable(device, channel, &value)) {
                channels[count++] = channel;
                current += value;
            }
        }
        if (!count) return 1; // Fixed-volume outputs use the script's fallback.
        current /= count;
    }
    // Initialize CoreAudio before taking the lock. Rapid wheel events may start
    // in parallel, but only their short read/modify/write transactions serialize.
    int lock = -1;
    const char *lock_path = getenv("SKETCHYBAR_VOLUME_LOCK");
    if (lock_path) {
        lock = open(lock_path, O_CREAT | O_RDWR | O_NOFOLLOW, 0600);
        if (lock < 0 || flock(lock, LOCK_EX) != 0) return 1;
    }
    current = 0;
    for (UInt32 i = 0; i < count; i++) {
        if (!readable(device, channels[i], &value)) return 1;
        current += value;
    }
    current /= count;
    bool muted = read_mute(device);
    if (set || (adjust && amount != 0)) {
        long target = set ? amount : lroundf(current * 100) + amount * 5;
        if (target < 0) target = 0;
        if (target > 100) target = 100;
        Float32 scalar = target / 100.0f;
        for (UInt32 i = 0; i < count; i++) {
            address = property(kAudioDevicePropertyVolumeScalar, channels[i]);
            if (!writable(device, address) ||
                AudioObjectSetPropertyData(device, &address, 0, NULL, sizeof(scalar), &scalar) != noErr)
                return 1;
        }
        current = scalar;
        if (set || target > 0) {
            muted = set ? strcmp(argv[3], "true") == 0 : false;
            set_mute(device, muted);
        }
    } else if (toggle) {
        muted = !muted;
        set_mute(device, muted);
    }
    printf("%.0f %s\n", current * 100, muted ? "true" : "false");
    if (lock >= 0) close(lock);
    return 0;
}
