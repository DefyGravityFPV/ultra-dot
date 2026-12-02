#include <QCoreApplication>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QLibrary>
#include <QRegularExpression>
#include <QThread>

#include <SDL.h>

#include <algorithm>
#include <array>
#include <cstdio>
#include <cstring>
#include <memory>
#include <stdexcept>

#include "simulation/simulatorinterface.h"

namespace {
constexpr int width = 480;
constexpr int height = 320;
constexpr int pixelCount = width * height;
constexpr int switchSf = 5;
constexpr int stickRightX = 3;
constexpr int keyExit = 1;
constexpr int keySys = 13;

class Recorder : public QObject {
  Q_OBJECT
public:
  explicit Recorder(SimulatorInterface &sim) : simulator(sim) {
    if (!connect(&simulator, SIGNAL(lcdChange(bool)), this, SLOT(capture(bool)), Qt::DirectConnection)) {
      throw std::runtime_error("Could not connect simulator LCD updates");
    }
  }

  void pump(int durationMs) {
    QElapsedTimer timer;
    timer.start();
    do {
      QCoreApplication::processEvents();
      QThread::msleep(2);
    } while (timer.elapsed() < durationMs);
  }

  void tap(int x, int y) {
    simulator.touchEvent(1, x, y);
    pump(100);
    simulator.touchEvent(0, x, y);
    pump(330);
  }

  void longPress(int key) {
    simulator.setKey(key, true);
    pump(800);
    simulator.setKey(key, false);
    pump(375);
  }

  void measure(const char *label, int durationMs) {
    int startUnique = unique;
    int startFlushes = flushes;
    QElapsedTimer timer;
    timer.start();
    pump(durationMs);
    double seconds = timer.nsecsElapsed() / 1e9;
    int changed = unique - startUnique;
    int lcdFlushes = flushes - startFlushes;
    std::printf("%s: %d distinct / %.3f s = %.2f FPS, %d flushed = %.2f/s\n", label,
                changed, seconds, changed / seconds, lcdFlushes, lcdFlushes / seconds);
    if (changed < 10) throw std::runtime_error("Too few changing LCD frames");
  }

  int scanX(uint16_t color, int atY) const {
    int sum = 0, count = 0;
    for (int y = atY - 5; y <= atY + 5; ++y) {
      for (int x = 13; x < width - 13; ++x) {
        if (pixel(x, y) == color) { sum += x; ++count; }
      }
    }
    return count ? sum / count : -1;
  }

  uint16_t pixel(int x, int y) const { return frame[x + width * y]; }

  void save(const QString &path) const {
    QFile f(path);
    if (!f.open(QIODevice::WriteOnly)) throw std::runtime_error("Could not capture the LCD");
    f.write("P6\n480 320\n255\n");
    QByteArray rgb(pixelCount * 3, Qt::Uninitialized);
    char *dst = rgb.data();
    for (auto pixel : frame) {
      *dst++ = static_cast<char>(((pixel >> 11) & 31) * 255 / 31);
      *dst++ = static_cast<char>(((pixel >> 5) & 63) * 255 / 63);
      *dst++ = static_cast<char>((pixel & 31) * 255 / 31);
    }
    f.write(rgb);
  }

private slots:
  void capture(bool) {
    const auto *lcd = simulator.getLcd();
    ++flushes;
    if (lcd && std::memcmp(frame.data(), lcd, sizeof(frame)) != 0) {
      std::memcpy(frame.data(), lcd, sizeof(frame));
      ++unique;
    }
    simulator.lcdFlushed();
  }

private:
  SimulatorInterface &simulator;
  std::array<uint16_t, pixelCount> frame{};
  int flushes = 0;
  int unique = 0;
};

void checkLevelOne(const QDir &card) {
  static const QRegularExpression levelOne(R"(^(?:UD1 1|UD2 ultra-dot standalone 1 1 1 [0-9a-f]{64})$)");
  for (const auto *path : {"SCRIPTS/UltraDot-best-a.dat", "SCRIPTS/UltraDot-best-b.dat"}) {
    QFile record(card.filePath(path));
    if (record.open(QIODevice::ReadOnly) && levelOne.match(QString::fromLatin1(record.readAll().trimmed())).hasMatch()) return;
  }
  throw std::runtime_error("SF did not start a fresh run and write the Level 1 record");
}

void reportDisplayTimer(QLibrary &library, const char *label) {
  // In the pinned LVGL 8 source, lv_timer_t begins with its uint32_t period.
  using GetRefreshTimer = const void *(*)(void *);
  auto refreshTimer = reinterpret_cast<GetRefreshTimer>(library.resolve("_lv_disp_get_refr_timer"));
  if (refreshTimer) {
    if (const void *timer = refreshTimer(nullptr)) {
      uint32_t period;
      std::memcpy(&period, timer, sizeof(period));
      std::printf("Display timer %s: %u ms\n", label, period);
    }
  }
}
}

int main(int argc, char **argv) {
  QCoreApplication app(argc, argv);
  if (argc != 5) {
    std::fputs("Usage: native-tx15 <simulator.so> <isolated SD> <output dir> <game|cadence|lifecycle>\n", stderr);
    return 2;
  }

  QLibrary library(QString::fromLocal8Bit(argv[1]));
  const QDir card(QString::fromLocal8Bit(argv[2]));
  const QDir output(QString::fromLocal8Bit(argv[3]));
  const QString scenario = QString::fromLatin1(argv[4]);
  if (!qEnvironmentVariableIsSet("SDL_AUDIODRIVER")) qputenv("SDL_AUDIODRIVER", "dummy");
  qputenv("SDL_VIDEODRIVER", "dummy");

  try {
    if (SDL_Init(SDL_INIT_AUDIO) != 0) throw std::runtime_error(SDL_GetError());
    const auto registerSimulator = reinterpret_cast<SimulatorFactory *(*)()>(library.resolve("registerSimu"));
    if (!registerSimulator) throw std::runtime_error(library.errorString().toStdString());
    std::unique_ptr<SimulatorFactory> factory(registerSimulator());
    std::unique_ptr<SimulatorInterface> sim(factory->create());
    Recorder lcd(*sim);
    sim->setSdPath(card.absolutePath(), card.absolutePath());
    sim->setVolumeGain(10);
    sim->init();
    if (auto &root = output; !root.exists() && !QDir().mkpath(root.absolutePath())) {
      throw std::runtime_error("Could not create output directory");
    }
    sim->start(nullptr, false);
    if (!sim->isRunning()) throw std::runtime_error("TX15 simulator failed to start");

    lcd.pump(2500);
    reportDisplayTimer(library, "before tool");
    lcd.save(output.filePath("home.ppm"));
    sim->setSwitch(switchSf, -1);
    lcd.longPress(keySys);
    lcd.tap(63, 22); // Apps tab of Radio Settings on EdgeTX 2.12.
    lcd.save(output.filePath("apps.ppm"));
    // The tagged TX-15 sorts its mic and spectrum tools ahead of Ultra Dot.
    lcd.tap(scenario == "game" ? 397 : 80, 98);
    lcd.save(output.filePath("opened.ppm"));

    if (scenario == "game") {
      sim->setSwitch(switchSf, 1);
      lcd.pump(700);
      sim->setSwitch(switchSf, -1);
      checkLevelOne(card);
      int y = 174;
      auto color = lcd.pixel(width / 2, y);
      int before = lcd.scanX(color, y);
      sim->setAnalogValue(stickRightX, 750);
      lcd.pump(400);
      sim->setAnalogValue(stickRightX, 0);
      int after = lcd.scanX(color, y);
      lcd.save(output.filePath("right-stick.ppm"));
      if (before < 0 || after < before + 40) throw std::runtime_error("Right stick did not move the player");
      std::printf("Native SF and score save passed; the right stick moved the dot from x=%d to x=%d\n", before, after);
    } else {
      lcd.pump(650);
    }

    reportDisplayTimer(library, "while first tool is active");
    lcd.measure(scenario == "game" ? "Ultra Dot" : "First tool", 6000);
    lcd.save(output.filePath("measured.ppm"));
    lcd.longPress(keyExit);
    reportDisplayTimer(library, "after exit");
    lcd.save(output.filePath("after-exit.ppm"));

    if (scenario == "lifecycle") {
      lcd.tap(240, 98);
      lcd.pump(650);
      lcd.measure("Non-opt-in tool after exit", 6000);
      lcd.save(output.filePath("after-reopen.ppm"));
    }

    sim->stop();
    sim.reset();
    factory.reset();
    SDL_Quit();
    return 0;
  } catch (const std::exception &e) {
    std::fprintf(stderr, "Headless TX15: %s\n", e.what());
    SDL_Quit();
    return 1;
  }
}

#include "native.moc"
