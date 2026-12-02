#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QLibrary>
#include <QProcess>
#include <QRegularExpression>
#include <QThread>

#include <SDL.h>

#include <algorithm>
#include <array>
#include <cstdio>
#include <cstring>
#include <limits>
#include <memory>
#include <stdexcept>
#include <time.h>

#include "simulation/simulatorinterface.h"

namespace {
constexpr int width = 480;
constexpr int height = 320;
constexpr int fps = 40;
constexpr qint64 millisecond = 1000000;
constexpr qint64 second = 1000 * millisecond;
constexpr qint64 framePeriod = second / fps;
constexpr int switchSF = 5;
constexpr int keySYS = 13;

qint64 monotonicNs() {
  timespec ts{};
  if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0) {
    throw std::runtime_error("Could not read the monotonic capture clock");
  }
  return static_cast<qint64>(ts.tv_sec) * second + ts.tv_nsec;
}

void writeText(const QString &path, const QByteArray &contents) {
  QFile file(path);
  if (!file.open(QIODevice::WriteOnly) || file.write(contents) != contents.size()) {
    throw std::runtime_error(("Could not write " + path).toStdString());
  }
}

int bestLevel(const QDir &card) {
  static const QRegularExpression signedScore(
      R"(^UD2 ultra-dot standalone 1 [1-9][0-9]* ([1-9][0-9]*) [0-9a-f]{64}$)");
  int best = 0;
  for (const auto *path : {"SCRIPTS/UltraDot-best-a.dat", "SCRIPTS/UltraDot-best-b.dat"}) {
    QFile file(card.filePath(path));
    if (!file.open(QIODevice::ReadOnly)) continue;
    const auto record = file.readAll().trimmed();
    bool ok = false;
    const int level = record.startsWith("UD1 ") ? record.mid(4).toInt(&ok)
        : signedScore.match(QString::fromLatin1(record)).captured(1).toInt(&ok);
    if (ok) best = std::max(best, level);
  }
  return best;
}

class Recorder : public QObject {
  Q_OBJECT
public:
  explicit Recorder(SimulatorInterface &sim) : simulator(sim) {
    if (!connect(&simulator, SIGNAL(lcdChange(bool)), this, SLOT(capture(bool)), Qt::DirectConnection)) {
      throw std::runtime_error("Could not connect simulator LCD updates");
    }
  }

  void pump(int milliseconds) {
    const auto deadline = monotonicNs() + milliseconds * millisecond;
    do {
      QCoreApplication::processEvents();
      QThread::msleep(2);
    } while (monotonicNs() < deadline);
  }

  void openTool() {
    simulator.setSwitch(switchSF, -1);
    simulator.setKey(keySYS, true);
    pump(800);
    simulator.setKey(keySYS, false);
    pump(375);
    tap(63, 22); // Apps tab of Radio Settings in EdgeTX 2.12.6.
    tap(80, 98); // The simulator-only tool name sorts first in every menu language.
  }

  void record(const QDir &card, const QDir &output, int maxSeconds) {
    const auto done = card.filePath("SCRIPTS/UltraDot-playthrough-done.txt");
    if (QFileInfo::exists(done) || bestLevel(card) != 0) {
      throw std::runtime_error("Playthrough recording requires a fresh simulator SD directory");
    }
    bool specifiedCadence = false;
    const int cadence = qEnvironmentVariableIntValue("ULTRA_DOT_CALLBACK_HZ", &specifiedCadence);
    const int expectedFps = specifiedCadence ? cadence : fps;
    if (expectedFps != 20 && expectedFps != 40) throw std::runtime_error("Expected 20 or 40 Hz");

    QProcess encoder;
    auto env = QProcessEnvironment::systemEnvironment();
    env.remove("LD_PRELOAD");
    encoder.setProcessEnvironment(env);
    encoder.setProcessChannelMode(QProcess::ForwardedChannels);
    encoder.setProgram(qEnvironmentVariable("FFMPEG", "ffmpeg"));
    encoder.setArguments({
        "-hide_banner", "-loglevel", "error", "-nostdin", "-f", "rawvideo",
        "-pixel_format", "rgb565le", "-video_size", "480x320", "-framerate",
        QString::number(fps), "-i", "pipe:0", "-an", "-c:v", "libx264",
        "-preset", "veryfast", "-threads", "2", "-crf", "18", "-pix_fmt", "yuv420p", "-y",
        qEnvironmentVariable("ULTRA_DOT_FFMPEG_OUTPUT", output.filePath("video-only.mkv")),
    });
    encoder.start();
    if (!encoder.waitForStarted(10000)) {
      throw std::runtime_error(("Could not start FFmpeg: " + encoder.errorString()).toStdString());
    }

    int frames = 0, reportedLevel = 0, firstGameFrame = 0;
    constexpr qint64 titleHold = 1500 * millisecond;
    constexpr qint64 endingHold = 2500 * millisecond;
    qint64 pressedAt = -1, stopAt = maxSeconds * second;
    bool heldSF = false, cadenceChecked = false;
    QByteArray reason;
    double nativeFps = 0;
    const auto start = monotonicNs();
    writeText(output.filePath("video-start-ns.txt"), QByteArray::number(start) + "\n");
    std::puts("Recording title, then starting the playthrough with SF.");
    while (true) {
      QCoreApplication::processEvents();
      const qint64 elapsed = monotonicNs() - start;
      if (elapsed >= stopAt) break;
      if (pressedAt < 0 && elapsed >= titleHold) {
        firstGameFrame = changedFrames;
        simulator.setSwitch(switchSF, 1);
        pressedAt = elapsed;
        heldSF = true;
      } else if (heldSF && elapsed - pressedAt >= 150 * millisecond) {
        simulator.setSwitch(switchSF, -1);
        heldSF = false;
      }
      if (pressedAt >= 0 && !cadenceChecked && elapsed - pressedAt >= 4 * second) {
        nativeFps = (changedFrames - firstGameFrame) * static_cast<double>(second) / (elapsed - pressedAt);
        cadenceChecked = true;
        if (reason.isEmpty() && (nativeFps < expectedFps * 0.75 || nativeFps > expectedFps * 1.25)) {
          throw std::runtime_error("Native LCD cadence did not match the selected 20 or 40 Hz recording mode.");
        }
      }
      const int target = static_cast<int>(elapsed / framePeriod) + 1;
      if (frames < target) {
        if (frames % (fps / 4) == 0) {
          const int level = bestLevel(card);
          if (level > reportedLevel) {
            reportedLevel = level;
            std::printf("Level %d at %.1f s\n", level, elapsed / static_cast<double>(second));
            std::fflush(stdout);
          }
          if (pressedAt >= 0 && elapsed - pressedAt >= second && reportedLevel < 1) {
            writeText(output.filePath("launch-failure.rgb565"),
                      QByteArray(reinterpret_cast<const char *>(frame.data()), sizeof(frame)));
            throw std::runtime_error("SF did not start the game or a fresh score could not be read");
          }
          if (reason.isEmpty()) {
            QFile result(done);
            if (result.open(QIODevice::ReadOnly)) {
              const auto firstLine = result.readLine().trimmed();
              if (firstLine == "reason=game-over" || firstLine == "reason=time-limit") {
                reason = firstLine.mid(7);
                stopAt = elapsed + endingHold;
                std::printf("Playthrough ended (%s). Holding the final screen.\n", reason.constData());
                std::fflush(stdout);
              }
            }
          }
        }
        while (frames < target) {
          const auto *pixels = reinterpret_cast<const char *>(frame.data());
          if (encoder.state() != QProcess::Running || encoder.write(pixels, sizeof(frame)) != sizeof(frame)) {
            throw std::runtime_error("FFmpeg stopped accepting LCD frames");
          }
          ++frames;
        }
        if (encoder.bytesToWrite() > static_cast<qint64>(sizeof(frame)) * fps &&
            !encoder.waitForBytesWritten(5000)) {
          throw std::runtime_error("FFmpeg could not keep up with capture");
        }
      }
      QThread::msleep(1);
    }

    if (heldSF) simulator.setSwitch(switchSF, -1);
    encoder.closeWriteChannel();
    if (!encoder.waitForFinished(30000) || encoder.exitStatus() != QProcess::NormalExit || encoder.exitCode() != 0) {
      throw std::runtime_error("FFmpeg did not finish the video stream");
    }
    writeText(output.filePath("video-frames.txt"), QByteArray::number(frames) + "\n");
    QByteArray summary = "reason=" + (reason.isEmpty() ? QByteArray("capture-time-cap") : reason) + "\n";
    summary += "level=" + QByteArray::number(reportedLevel) + "\n";
    summary += "frames=" + QByteArray::number(frames) + "\n";
    summary += "native-fps=" + QByteArray::number(nativeFps, 'f', 2) + "\n";
    summary += "sf-offset-ns=" + QByteArray::number(pressedAt) + "\n";
    writeText(output.filePath("capture-summary.txt"), summary);
    std::fputs(summary.constData(), stdout);
  }

private slots:
  void capture(bool) {
    const auto *lcd = simulator.getLcd();
    if (lcd && std::memcmp(frame.data(), lcd, sizeof(frame)) != 0) {
      std::memcpy(frame.data(), lcd, sizeof(frame));
      ++changedFrames;
    }
    simulator.lcdFlushed();
  }

private:
  void tap(int x, int y) {
    simulator.touchEvent(1, x, y);
    pump(100);
    simulator.touchEvent(0, x, y);
    pump(330);
  }

  SimulatorInterface &simulator;
  std::array<uint16_t, width * height> frame{};
  int changedFrames = 0;
};
}

int main(int argc, char **argv) {
  QCoreApplication app(argc, argv);
  if (argc != 5) {
    std::fputs("Usage: native-playthrough <TX-15 simulator.so> <isolated SD> <capture dir> <max seconds>\n", stderr);
    return 2;
  }
  bool validDuration = false;
  const int seconds = QString::fromLatin1(argv[4]).toInt(&validDuration);
  if (!validDuration || seconds < 5 || seconds > std::numeric_limits<int>::max() / fps) {
    std::fputs("Capture duration must fit the 40 FPS frame counter.\n", stderr);
    return 2;
  }
  const QDir card(QString::fromLocal8Bit(argv[2]));
  const QDir output(QString::fromLocal8Bit(argv[3]));
  QLibrary library(QString::fromLocal8Bit(argv[1]));
  qputenv("SDL_VIDEODRIVER", "dummy");
  qputenv("SDL_AUDIODRIVER", "dummy");

  try {
    if (SDL_Init(SDL_INIT_AUDIO) != 0) throw std::runtime_error(SDL_GetError());
    {
      const auto registerSimulator = reinterpret_cast<SimulatorFactory *(*)()>(library.resolve("registerSimu"));
      if (!registerSimulator) throw std::runtime_error(library.errorString().toStdString());
      std::unique_ptr<SimulatorFactory> factory(registerSimulator());
      std::unique_ptr<SimulatorInterface> sim(factory->create());
      Recorder recorder(*sim);
      sim->setSdPath(card.absolutePath(), card.absolutePath());
      sim->setVolumeGain(10);
      sim->init();
      sim->start(nullptr, false);
      if (!sim->isRunning()) throw std::runtime_error("TX-15 simulator failed to start");
      recorder.pump(2500);
      recorder.openTool();
      recorder.record(card, output, seconds);
      sim->stop();
    }
    SDL_Quit();
    return 0;
  } catch (const std::exception &error) {
    std::fprintf(stderr, "Headless playthrough: %s\n", error.what());
    SDL_Quit();
    return 1;
  }
}

#include "native-playthrough.moc"
