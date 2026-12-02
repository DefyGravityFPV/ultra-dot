#define _POSIX_C_SOURCE 200809L

#include <SDL.h>
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

static SDL_AudioDeviceID capture_device;
static FILE *capture_file;

static Uint64 monotonic_ns(void)
{
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    return (Uint64)now.tv_sec * 1000000000 + now.tv_nsec;
}

SDL_AudioDeviceID SDLCALL SDL_OpenAudioDevice(const char *device, int iscapture,
                                             const SDL_AudioSpec *desired, SDL_AudioSpec *obtained,
                                             int allowed_changes)
{
    static SDL_AudioDeviceID (SDLCALL *open_audio)(const char *, int, const SDL_AudioSpec *, SDL_AudioSpec *, int);
    if (!open_audio) open_audio = dlsym(RTLD_NEXT, "SDL_OpenAudioDevice");
    SDL_AudioDeviceID id = open_audio(device, iscapture, desired, obtained, allowed_changes);
    const char *path = getenv("ULTRA_DOT_AUDIO_TAP");
    if (!id || iscapture || !path || capture_file) return id;

    const SDL_AudioSpec *format = obtained ? obtained : desired;
    if (format->format != AUDIO_S16LSB || format->channels != 1 || format->callback) {
        fputs("Audio capture requires queued mono S16LE playback.\n", stderr);
        return id;
    }
    capture_file = fopen(path, "wb");
    if (!capture_file) {
        perror(path);
        return id;
    }
    capture_device = id;
    Uint32 rate = SDL_SwapLE32((Uint32)format->freq);
    fwrite("UDAPCM1\n", 1, 8, capture_file);
    fwrite(&rate, sizeof(rate), 1, capture_file);
    return id;
}

int SDLCALL SDL_QueueAudio(SDL_AudioDeviceID device, const void *data, Uint32 length)
{
    static int (SDLCALL *queue_audio)(SDL_AudioDeviceID, const void *, Uint32);
    static Uint32 (SDLCALL *queued_audio_size)(SDL_AudioDeviceID);
    if (!queue_audio) queue_audio = dlsym(RTLD_NEXT, "SDL_QueueAudio");
    if (!capture_file || device != capture_device) return queue_audio(device, data, length);
    if (!queued_audio_size) queued_audio_size = dlsym(RTLD_NEXT, "SDL_GetQueuedAudioSize");

    Uint32 pending = SDL_SwapLE32(queued_audio_size(device));
    Uint64 when = SDL_SwapLE64(monotonic_ns());
    int result = queue_audio(device, data, length);
    if (result == 0 && length > 0) {
        Uint32 size = SDL_SwapLE32(length);
        fwrite(&when, sizeof(when), 1, capture_file);
        fwrite(&pending, sizeof(pending), 1, capture_file);
        fwrite(&size, sizeof(size), 1, capture_file);
        fwrite(data, 1, length, capture_file);
    }
    return result;
}

void SDLCALL SDL_CloseAudioDevice(SDL_AudioDeviceID device)
{
    static void (SDLCALL *close_audio)(SDL_AudioDeviceID);
    if (!close_audio) close_audio = dlsym(RTLD_NEXT, "SDL_CloseAudioDevice");
    close_audio(device);
    if (capture_file && device == capture_device) {
        if (fclose(capture_file) != 0) perror("Audio capture");
        capture_file = NULL;
    }
}
