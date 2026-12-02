"""Place captured EdgeTX SDL PCM packets on the recorded LCD timeline."""

import argparse
import struct
import wave
from pathlib import Path


HEADER = struct.Struct("<8sI")
PACKET = struct.Struct("<QII")
NS_PER_SECOND = 1_000_000_000
SAMPLE_BYTES = 2


def read_exact(stream, size):
    data = stream.read(size)
    if len(data) != size:
        raise ValueError("Truncated native audio capture")
    return data


def align(run_dir, fps):
    start_ns = int((run_dir / "video-start-ns.txt").read_text())
    frames = int((run_dir / "video-frames.txt").read_text())
    if start_ns <= 0 or frames <= 0:
        raise ValueError("Missing first-frame timing or frame count")

    with (run_dir / "audio-packets.bin").open("rb") as stream:
        magic, rate = HEADER.unpack(read_exact(stream, HEADER.size))
        if magic != b"UDAPCM1\n" or not 8000 <= rate <= 192000:
            raise ValueError("Unsupported audio capture format")

        samples = (frames * rate + fps // 2) // fps
        pcm = bytearray(samples * SAMPLE_BYTES)
        tail = None
        packets = 0
        while packet := stream.read(PACKET.size):
            if len(packet) != PACKET.size:
                raise ValueError("Truncated native audio packet header")
            when, pending, size = PACKET.unpack(packet)
            if size == 0 or size % SAMPLE_BYTES or pending % SAMPLE_BYTES or size > 2 * rate:
                raise ValueError("Invalid native audio packet size")
            data = read_exact(stream, size)

            # A nonempty SDL queue means the new PCM follows the preceding packet
            # without a gap. Restart from monotonic time after an audible gap.
            estimated_start = round((when - start_ns) * rate / NS_PER_SECOND) + pending // SAMPLE_BYTES
            first = tail if pending and tail is not None else estimated_start
            if tail is not None:
                first = max(first, tail)
            tail = first + size // SAMPLE_BYTES
            target_start, target_end = max(0, first), min(samples, tail)
            if target_end > target_start:
                source_start = (target_start - first) * SAMPLE_BYTES
                source_end = (target_end - first) * SAMPLE_BYTES
                pcm[target_start * SAMPLE_BYTES : target_end * SAMPLE_BYTES] = data[source_start:source_end]
                packets += 1

    if not any(pcm):
        raise ValueError("No audible native simulator samples landed in the recorded video")
    with wave.open(str(run_dir / "audio.wav"), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(SAMPLE_BYTES)
        output.setframerate(rate)
        output.writeframes(pcm)
    print(f"Aligned {packets} native audio packets at {rate} Hz over {samples / rate:.3f} s")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("run_directory", type=Path)
    parser.add_argument("--fps", type=int, default=40)
    args = parser.parse_args()
    if args.fps <= 0:
        parser.error("--fps must be positive")
    try:
        align(args.run_directory, args.fps)
    except (OSError, ValueError) as exc:
        parser.exit(1, f"Could not align audio: {exc}\n")


if __name__ == "__main__":
    main()
