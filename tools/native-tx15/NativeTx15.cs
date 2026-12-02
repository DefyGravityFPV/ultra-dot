using System;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Threading;

// Host the validated Companion TX15 DLL without QtGui, a window, or OS input.
// These C++ exports and object layouts are specific to the DLL hashes in the launcher.
public sealed class NativeTx15
{
    private const string Qt = "Qt6Core.dll";
    private const string Sim = "libedgetx-tx15-simulator.dll";
    private const string Sdl = "SDL2.dll";
    private const int Width = 480, Height = 320;
    private const int SdlAudio = 0x10;
    private const byte Sf = 5, RightHorizontal = 3;

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true, ExactSpelling = true)]
    private static extern IntPtr LoadLibraryExW(string path, IntPtr unused, uint flags);

    [DllImport(Sdl, CallingConvention = CallingConvention.Cdecl, EntryPoint = "SDL_setenv")]
    private static extern int SdlEnv(string name, string value, int overwrite);
    [DllImport(Sdl, CallingConvention = CallingConvention.Cdecl, EntryPoint = "SDL_InitSubSystem")]
    private static extern int SdlInit(int flags);
    [DllImport(Sdl, CallingConvention = CallingConvention.Cdecl, EntryPoint = "SDL_QuitSubSystem")]
    private static extern void SdlQuit(int flags);

    [DllImport(Qt, EntryPoint = "??0QCoreApplication@@QEAA@AEAHPEAPEADH@Z")]
    private static extern IntPtr AppNew(IntPtr app, ref int argc, IntPtr argv, int flags);
    [DllImport(Qt, EntryPoint = "??1QCoreApplication@@UEAA@XZ")]
    private static extern void AppFree(IntPtr app);
    [DllImport(Qt, EntryPoint = "?processEvents@QCoreApplication@@SAXV?$QFlags@W4ProcessEventsFlag@QEventLoop@@@@@Z")]
    private static extern void ProcessEvents(int flags);
    [DllImport(Qt, EntryPoint = "?fromWCharArray@QString@@SA?AV1@PEB_W_J@Z")]
    private static extern IntPtr StringFromWide(IntPtr result, [MarshalAs(UnmanagedType.LPWStr)] string chars, long length);
    [DllImport(Qt, EntryPoint = "??1QString@@QEAA@XZ")]
    private static extern void StringFree(IntPtr value);
    [DllImport(Qt, EntryPoint = "?connect@QObject@@SA?AVConnection@QMetaObject@@PEBV1@PEBD01W4ConnectionType@Qt@@@Z")]
    private static extern IntPtr Connect(IntPtr result, IntPtr sender, string signal, IntPtr receiver, string slot, int type);
    [DllImport(Qt, EntryPoint = "??1Connection@QMetaObject@@QEAA@XZ")]
    private static extern void ConnectionFree(IntPtr connection);

    [DllImport(Sim, EntryPoint = "??0OpenTxSimulator@@QEAA@XZ")]
    private static extern IntPtr SimNew(IntPtr sim);
    [DllImport(Sim, EntryPoint = "??1OpenTxSimulator@@UEAA@XZ")]
    private static extern void SimFree(IntPtr sim);
    [DllImport(Sim, EntryPoint = "?init@OpenTxSimulator@@UEAAXXZ")]
    private static extern void Init(IntPtr sim);
    [DllImport(Sim, EntryPoint = "?setSdPath@OpenTxSimulator@@UEAAXAEBVQString@@0@Z")]
    private static extern void SetPath(IntPtr sim, IntPtr sdPath, IntPtr settingsPath);
    [DllImport(Sim, EntryPoint = "?start@OpenTxSimulator@@UEAAXPEBD_N@Z")]
    private static extern void Start(IntPtr sim, IntPtr filename, [MarshalAs(UnmanagedType.I1)] bool tests);
    [DllImport(Sim, EntryPoint = "?stop@OpenTxSimulator@@UEAAXXZ")]
    private static extern void Stop(IntPtr sim);
    [DllImport(Sim, EntryPoint = "?isRunning@OpenTxSimulator@@UEAA_NXZ")]
    [return: MarshalAs(UnmanagedType.I1)]
    private static extern bool IsRunning(IntPtr sim);
    [DllImport(Sim, EntryPoint = "?getLcd@OpenTxSimulator@@UEAAPEAEXZ")]
    private static extern IntPtr GetLcd(IntPtr sim);
    [DllImport(Sim, EntryPoint = "?setAnalogValue@OpenTxSimulator@@UEAAXEF@Z")]
    private static extern void SetAnalog(IntPtr sim, byte axis, short value);
    [DllImport(Sim, EntryPoint = "?setSwitch@OpenTxSimulator@@UEAAXEC@Z")]
    private static extern void SetSwitch(IntPtr sim, byte index, sbyte value);
    [DllImport(Sim, EntryPoint = "?touchEvent@OpenTxSimulator@@UEAAXHHH@Z")]
    private static extern void TouchEvent(IntPtr sim, int type, int x, int y);

    private byte[] frame = new byte[Width * Height * 2];
    private byte[] sample = new byte[Width * Height * 2];
    private int updates;

    public static void Run(string binPath, string sdPath, string outputPath, bool game, int measurementMs)
    {
        foreach (string library in new[] { Qt, Sdl, Sim })
        {
            if (LoadLibraryExW(Path.Combine(binPath, library), IntPtr.Zero, 0x1100) == IntPtr.Zero)
                throw new Win32Exception(Marshal.GetLastWin32Error(), "Could not load " + library);
        }

        SdlEnv("SDL_AUDIODRIVER", "dummy", 1);
        SdlEnv("SDL_VIDEODRIVER", "dummy", 1);
        if (SdlInit(SdlAudio) != 0)
            throw new InvalidOperationException("Could not initialize SDL dummy audio.");

        IntPtr app = Allocate(2048), sim = Allocate(8192), argv = Allocate(16);
        IntPtr arg0 = Marshal.StringToHGlobalAnsi("ultra-dot-native-tx15");
        Marshal.WriteIntPtr(argv, arg0);
        int argc = 1;
        AppNew(app, ref argc, argv, 0);
        SimNew(sim);
        try
        {
            ConnectLcd(sim);
            SetSdDirectory(sim, sdPath);
            Init(sim);
            Start(sim, IntPtr.Zero, false);
            if (!IsRunning(sim))
                throw new InvalidOperationException("The TX15 simulator did not start.");

            new NativeTx15().Exercise(sim, sdPath, outputPath, game, measurementMs);
        }
        finally
        {
            if (IsRunning(sim)) Stop(sim);
            SimFree(sim);
            AppFree(app);
            foreach (IntPtr allocation in new[] { app, sim, argv, arg0 }) Marshal.FreeHGlobal(allocation);
            SdlQuit(SdlAudio);
        }
    }

    private static IntPtr Allocate(int length)
    {
        IntPtr result = Marshal.AllocHGlobal(length);
        Marshal.Copy(new byte[length], 0, result, length);
        return result;
    }

    private static void SetSdDirectory(IntPtr sim, string path)
    {
        IntPtr native = Allocate(32);
        StringFromWide(native, path, path.Length);
        try { SetPath(sim, native, native); }
        finally
        {
            StringFree(native);
            Marshal.FreeHGlobal(native);
        }
    }

    private static void ConnectLcd(IntPtr sim)
    {
        IntPtr connection = Allocate(16);
        Connect(connection, sim, "2lcdChange(bool)", sim, "1lcdFlushed()", 1);
        bool connected = Marshal.ReadIntPtr(connection) != IntPtr.Zero;
        ConnectionFree(connection);
        Marshal.FreeHGlobal(connection);
        if (!connected) throw new InvalidOperationException("Could not connect the LCD flush acknowledgement.");
    }

    private void Exercise(IntPtr sim, string sdPath, string outputPath, bool game, int measurementMs)
    {
        Pump(sim, 2500);
        SetSwitch(sim, Sf, -1);

        // These are inputs on the simulated radio screen, in TX15 LCD pixels.
        Tap(sim, 22, 18);   // Open the home-screen menu.
        Tap(sim, 357, 70);  // Tools.
        Tap(sim, 42, 149);  // Apps.
        Save(Path.Combine(outputPath, "apps.bmp"));
        Tap(sim, 80, 73);   // The isolated SD has exactly one tool.

        if (game)
        {
            Save(Path.Combine(outputPath, "title.bmp"));
            SetSwitch(sim, Sf, 1);
            Pump(sim, 700);
            SetSwitch(sim, Sf, -1);
            var levelOne = new Regex(@"^(?:UD1 1|UD2 ultra-dot standalone 1 1 1 [0-9a-f]{64})$");
            bool saved = false;
            foreach (var name in new[] { "UltraDot-best-a.dat", "UltraDot-best-b.dat" })
            {
                string record = Path.Combine(sdPath, "SCRIPTS", name);
                if (File.Exists(record) && levelOne.IsMatch(File.ReadAllText(record).Trim())) saved = true;
            }
            if (!saved)
                throw new InvalidOperationException("SF did not start a fresh run and write the Level 1 record.");

            // Sample the centered player's core color before applying input.
            const int startY = 174;
            int playerColor = Pixel(Width / 2, startY);
            int before = FindPlayerX(playerColor, startY);
            SetAnalog(sim, RightHorizontal, 750);
            Pump(sim, 400);
            SetAnalog(sim, RightHorizontal, 0);
            int after = FindPlayerX(playerColor, startY);
            Save(Path.Combine(outputPath, "right-stick.bmp"));
            if (before < 0 || after < before + 40)
                throw new InvalidOperationException($"Player dot did not move right as expected ({before} → {after}).");
            Console.WriteLine($"SF started level 1, the record was saved, and the right stick moved the dot from x={before} to x={after}.");
        }
        else
        {
            Pump(sim, 650);
        }

        int beforeMeasure = updates;
        using var host = Process.GetCurrentProcess();
        TimeSpan cpuBefore = host.TotalProcessorTime;
        var timer = Stopwatch.StartNew();
        Pump(sim, measurementMs);
        double elapsed = timer.Elapsed.TotalSeconds;
        host.Refresh();
        double cpuMs = (host.TotalProcessorTime - cpuBefore).TotalMilliseconds;
        int count = updates - beforeMeasure;
        Save(Path.Combine(outputPath, game ? "play.bmp" : "cadence.bmp"));
        if (count < 10) throw new InvalidOperationException("The LCD did not receive the expected changing frames.");
        Console.WriteLine(FormattableString.Invariant($"{count} distinct framebuffer updates / {elapsed:F3} wall seconds = {count / elapsed:F2} Hz"));
        Console.WriteLine(FormattableString.Invariant($"Host CPU, including native firmware and sampling: {cpuMs / elapsed:F0} ms per wall second"));

        if (!game)
        {
            var result = Path.Combine(sdPath, "SCRIPTS", "cadence.txt");
            if (!File.Exists(result)) throw new InvalidOperationException("The Lua callback measurement did not finish.");
            Console.WriteLine(File.ReadAllText(result).Trim());
        }
    }

    private void Tap(IntPtr sim, int x, int y)
    {
        TouchEvent(sim, 1, x, y);
        Pump(sim, 100);
        TouchEvent(sim, 0, x, y);
        Pump(sim, 330);
    }

    private void Pump(IntPtr sim, int milliseconds)
    {
        var timer = Stopwatch.StartNew();
        do
        {
            ProcessEvents(0);
            IntPtr lcd = GetLcd(sim);
            if (lcd != IntPtr.Zero)
            {
                Marshal.Copy(lcd, sample, 0, sample.Length);
                if (!sample.AsSpan().SequenceEqual(frame))
                {
                    var previous = frame;
                    frame = sample;
                    sample = previous;
                    updates++;
                }
            }
            Thread.Sleep(4);
        } while (timer.ElapsedMilliseconds < milliseconds);
    }

    private int Pixel(int x, int y)
    {
        int index = (y * Width + x) * 2;
        return frame[index] | (frame[index + 1] << 8);
    }

    private int FindPlayerX(int color, int startY)
    {
        // Only look near the horizontal path taken by the stick smoke test.
        int count = 0, sum = 0;
        for (int y = startY - 5; y <= startY + 5; y++)
        {
            for (int x = 13; x < 467; x++)
            {
                if (Pixel(x, y) != color) continue;
                count++;
                sum += x;
            }
        }
        return count == 0 ? -1 : sum / count;
    }

    private void Save(string path)
    {
        using var bmp = new BinaryWriter(File.Create(path));
        const int bytes = Width * Height * 3;
        bmp.Write((ushort)0x4d42);
        foreach (int field in new[] { 54 + bytes, 0, 54, 40, Width, -Height }) bmp.Write(field);
        bmp.Write((ushort)1);
        bmp.Write((ushort)24);
        foreach (int field in new[] { 0, bytes, 0, 0, 0, 0 }) bmp.Write(field);

        var rgb = new byte[bytes];
        for (int i = 0, j = 0; i < frame.Length; i += 2, j += 3)
        {
            int value = frame[i] | (frame[i + 1] << 8);
            rgb[j] = (byte)((value & 31) * 255 / 31);
            rgb[j + 1] = (byte)(((value >> 5) & 63) * 255 / 63);
            rgb[j + 2] = (byte)(((value >> 11) & 31) * 255 / 31);
        }
        bmp.Write(rgb);
    }
}
