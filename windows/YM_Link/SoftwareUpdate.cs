using Microsoft.Win32;
using System.Diagnostics;
using System.IO;
using System.Net.Http;
using System.Windows.Threading;

namespace YM_Link;

// The portable ZIP is never overwritten or silently converted to an installed copy.
internal sealed class SoftwareUpdate(Action changed)
{
    private const string Preferences = @"Software\Youmu\YM_Link\Updates";
    private const string Uninstall = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\Youmu.YM_Link.Preview.x64_is1";
    private readonly DispatcherTimer timer = new() { Interval = TimeSpan.FromHours(1) };
    private CancellationTokenSource? request;
    private (LinkRelease Release, string File)? staged;
    internal static readonly Version Current = typeof(SoftwareUpdate).Assembly.GetName().Version!;
    internal bool Automatic { get; private set; }
    internal string Status { get; private set; } = "";
    internal string? Next => staged?.Release.Version.ToString();
    internal bool CanCheck => staged == null && request == null;

    private static bool Installed()
    {
        using var key = Registry.CurrentUser.OpenSubKey(Uninstall);
        return key?.GetValue("DisplayVersion") is string version && Version.TryParse(version, out var installed) &&
            installed <= Current && key.GetValue("InstallLocation") is string path && Path.IsPathFullyQualified(path) &&
            string.Equals(Path.TrimEndingDirectorySeparator(Path.GetFullPath(path)),
                Path.TrimEndingDirectorySeparator(AppContext.BaseDirectory), StringComparison.OrdinalIgnoreCase);
    }

    internal static bool Installing()
    {
        try
        {
            using var key = Registry.CurrentUser.OpenSubKey(Preferences);
            if (key?.GetValue("InstallerPid") is not int pid || key.GetValue("Staging") is not string id ||
                !Guid.TryParseExact(id, "N", out _)) return false;
            using var process = Process.GetProcessById(pid);
            var path = Path.Combine(App.StateDirectory, "Updates", id, "setup.exe");
            return string.Equals(process.MainModule?.FileName, path, StringComparison.OrdinalIgnoreCase);
        }
        catch { return false; }
    }

    internal void Start()
    {
        try
        {
            using var key = Registry.CurrentUser.CreateSubKey(Preferences);
            Automatic = key.GetValue("Automatic") is not 0;
            if (key.GetValue("Staging") is string id && Guid.TryParseExact(id, "N", out _))
                Discard(Path.Combine(App.StateDirectory, "Updates", id, "setup.exe"));
            if (key.GetValue("Pending") is string version && Version.TryParse(version, out var next) && next > Current)
                Status = "update_failed";
            key.DeleteValue("InstallerPid", false);
            key.DeleteValue("Pending", false);
            timer.Tick += (_, _) => Schedule();
            timer.Start();
            Schedule();
        }
        catch { Status = "update_failed"; }
        changed();
    }

    private void Schedule()
    {
        if (!Automatic || !CanCheck) return;
        try
        {
            using var key = Registry.CurrentUser.OpenSubKey(Preferences);
            if (key?.GetValue("Checked") is long last && DateTime.UtcNow.Ticks - last is >= 0 and < TimeSpan.TicksPerDay) return;
            Check(true);
        }
        catch { Status = "update_failed"; changed(); }
    }

    internal void Toggle(bool enabled)
    {
        if (enabled == Automatic) return;
        Cancel();
        try
        {
            using var key = Registry.CurrentUser.CreateSubKey(Preferences);
            key.SetValue("Automatic", enabled ? 1 : 0);
            Automatic = enabled;
            Status = "";
            if (enabled) Check(false);
        }
        catch { Status = "update_failed"; }
        changed();
    }

    internal async void Check(bool background)
    {
        if (!CanCheck) return;
        using var operation = new CancellationTokenSource();
        request = operation;
        string? pending = null;
        try
        {
            if (!background) Status = "update_checking";
            changed();
            using var client = new HttpClient(new HttpClientHandler { AllowAutoRedirect = false, UseCookies = false });
            using var envelope = new MemoryStream();
            var found = await LinkRelease.Download(client, LinkRelease.Feed, envelope, 16384, operation.Token);
            operation.Token.ThrowIfCancellationRequested();
            using var prefs = Registry.CurrentUser.CreateSubKey(Preferences);
            var skipped = background ? prefs.GetValue("Skipped") as string : null;
            var update = found ? LinkRelease.Verify(envelope.ToArray(), LinkRelease.PublicKey(), Current, skipped) : null;
            if (update == null)
            {
                Status = background ? "" : "update_current";
                using var key = Registry.CurrentUser.CreateSubKey(Preferences);
                key.SetValue("Checked", DateTime.UtcNow.Ticks, RegistryValueKind.QWord);
                return;
            }
            if (!Installed())
            {
                Status = "update_manual";
                using var key = Registry.CurrentUser.CreateSubKey(Preferences);
                key.SetValue("Checked", DateTime.UtcNow.Ticks, RegistryValueKind.QWord);
                return;
            }
            Status = "update_downloading";
            changed();
            var id = Guid.NewGuid().ToString("N");
            using (var key = Registry.CurrentUser.CreateSubKey(Preferences)) key.SetValue("Staging", id);
            var folder = Path.Combine(App.StateDirectory, "Updates", id);
            Directory.CreateDirectory(folder);
            pending = Path.Combine(folder, "setup.exe");
            using (var file = new FileStream(pending, FileMode.CreateNew, FileAccess.ReadWrite, FileShare.None, 65536, true))
            {
                await LinkRelease.Download(client, update.Url, file, update.Length, operation.Token);
                await Task.Run(() => update.CheckFile(file));
            }
            operation.Token.ThrowIfCancellationRequested();
            staged = (update, pending);
            pending = null;
            Status = "update_ready";
        }
        catch { if (!operation.IsCancellationRequested) Status = "update_failed"; }
        finally
        {
            if (pending != null) Discard(pending);
            if (request == operation) { request = null; changed(); }
        }
    }

    private static void Discard(string file)
    {
        try { File.Delete(file); Directory.Delete(Path.GetDirectoryName(file)!); }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException) { }
    }

    internal void CancelPending()
    {
        var version = Next;
        Cancel();
        Status = "";
        try
        {
            if (version != null)
            {
                using var key = Registry.CurrentUser.CreateSubKey(Preferences);
                key.SetValue("Skipped", version);
                key.SetValue("Checked", DateTime.UtcNow.Ticks, RegistryValueKind.QWord);
            }
        }
        catch { Status = "update_failed"; }
        changed();
    }

    private void Cancel()
    {
        request?.Cancel();
        request = null;
        if (staged is { } item) Discard(item.File);
        staged = null;
    }

    internal void Finish()
    {
        timer.Stop();
        request?.Cancel();
        if (staged is not { } item) return;
        try
        {
            if (!Installed()) { Discard(item.File); return; }
            using var file = File.Open(item.File, FileMode.Open, FileAccess.Read, FileShare.Read);
            item.Release.CheckFile(file);
            using var key = Registry.CurrentUser.CreateSubKey(Preferences);
            key.SetValue("Pending", item.Release.Version.ToString());
            var start = new ProcessStartInfo(item.File) { UseShellExecute = false, WorkingDirectory = Environment.SystemDirectory };
            foreach (var arg in new[] { "/SP-", "/SILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/NOCLOSEAPPLICATIONS",
                "/CURRENTUSER", "/DIR=" + Path.TrimEndingDirectorySeparator(AppContext.BaseDirectory) })
                start.ArgumentList.Add(arg);
            start.ArgumentList.Add("/YMUPDATEPID=" + Environment.ProcessId);
            using var setup = Process.Start(start) ?? throw new IOException();
            key.SetValue("InstallerPid", setup.Id);
        }
        catch { Discard(item.File); }
        staged = null;
    }
}
