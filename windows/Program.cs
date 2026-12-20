using System.Diagnostics;
using System.Reflection;
using System.Text.Json;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;
using Timer = System.Windows.Forms.Timer;

namespace MonthlyPlanner;

static class Program
{
    public static readonly string Root = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Monthly Planner");
    public static readonly Version Version = Assembly.GetExecutingAssembly().GetName().Version!;
    public static string Resource(string name)
    {
        using var reader = new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream(name)!);
        return reader.ReadToEnd();
    }

    [STAThread]
    static int Main()
    {
        ApplicationConfiguration.Initialize();
#if PLANNER_SMOKE
        return Smoke.Run();
#else
        try
        {
            (WindowsUpdate Release, string Path)? install;
            using (var mutex = new Mutex(false, "MonthlyPlanner.Desktop.Windows", out var first))
            {
                if (!first)
                {
                    MessageBox.Show("Monthly Planner is already open.\n月计划表已打开。", "Monthly Planner");
                    return 0;
                }
                using var store = new Store(Root);
                using var window = new PlannerWindow(store, Root);
                Application.Run(window);
                install = window.Install;
            }
            if (install is { } next)
            {
                using var locked = File.OpenRead(next.Path);
                next.Release.VerifyFile(next.Path);
                Process.Start(new ProcessStartInfo(next.Path, "/NORESTART") { UseShellExecute = false });
            }
            return 0;
        }
        catch (Exception e)
        {
            MessageBox.Show(e.Message, "Monthly Planner", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
#endif
    }
}

sealed class PlannerWindow : Form
{
    readonly WebView2 web = new() { Dock = DockStyle.Fill };
    readonly Store store;
    readonly string folder;
    readonly Timer backup = new() { Interval = 2000 };
    readonly Timer midnight = new() { Interval = 30000 };
    readonly CancellationTokenSource stop = new();
    bool loaded, closing, allowClose, checking, backupFailed;
    TaskCompletionSource<bool>? flush;
    public (WindowsUpdate Release, string Path)? Install { get; private set; }
    string Tr(string zh, string en) => store.Chinese ? zh : en;
    string Title => "Monthly Planner  " + Program.Version.ToString(3);

    public PlannerWindow(Store store, string folder)
    {
        this.store = store;
        this.folder = folder;
        Text = Title;
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        StartPosition = FormStartPosition.CenterScreen;
        MinimumSize = new Size(720, 500);
        Size = new Size(1440, 900);
        WindowState = FormWindowState.Maximized;
        Controls.Add(web);
        backup.Tick += (_, _) => { backup.Stop(); Backup(); };
        midnight.Tick += (_, _) => { if (DateTime.Today != store.LastBackup) Backup(); };
        Shown += async (_, _) => await Start();
        FormClosing += ClosingWindow;
    }

    async Task Start()
    {
        try
        {
            var env = await CoreWebView2Environment.CreateAsync(null, Path.Combine(folder, "WebView2"));
            if (IsDisposed) return;
            await web.EnsureCoreWebView2Async(env);
            var core = web.CoreWebView2;
            core.Settings.AreDevToolsEnabled = false;
            core.Settings.AreDefaultContextMenusEnabled = false;
            core.Settings.AreBrowserAcceleratorKeysEnabled = false;
            core.Settings.AreHostObjectsAllowed = false;
            core.Settings.IsGeneralAutofillEnabled = false;
            core.Settings.IsPasswordAutosaveEnabled = false;
            web.AllowExternalDrop = false;
            core.NewWindowRequested += (_, e) => e.Handled = true;
            core.PermissionRequested += (_, e) => e.State = CoreWebView2PermissionState.Deny;
            // Serve exactly one embedded document. Never give a remote page access to the bridge.
            const string page = "https://monthlyplanner.invalid/index.html";
            var html = Program.Resource("Planner.html")
                .Replace("window.webkit.messageHandlers.planner.postMessage", "window.plannerPost")
                .Replace("<script>", "<script>\n" + Program.Resource("bridge.js") + "\n");
            var bytes = System.Text.Encoding.UTF8.GetBytes(html);
            core.AddWebResourceRequestedFilter("*", CoreWebView2WebResourceContext.All,
                CoreWebView2WebResourceRequestSourceKinds.All);
            core.WebResourceRequested += (_, e) =>
            {
                e.Response = e.Request.Uri == page && e.ResourceContext == CoreWebView2WebResourceContext.Document
                    ? env.CreateWebResourceResponse(new MemoryStream(bytes, false), 200, "OK",
                        "Content-Type: text/html; charset=utf-8\r\nCache-Control: no-store")
                    : env.CreateWebResourceResponse(null, 403, "Forbidden", "");
            };
            core.NavigationStarting += (_, e) => e.Cancel = loaded || e.Uri != page;
#if PLANNER_SMOKE
            core.NavigationCompleted += (_, e) => Smoke.Log($"navigation {e.IsSuccess} {e.WebErrorStatus} {core.Source}");
            core.Settings.AreDefaultScriptDialogsEnabled = false;
            core.ScriptDialogOpening += (_, e) => Smoke.Log(e.Message);
#endif
            core.WebMessageReceived += (_, e) =>
            {
#if PLANNER_SMOKE
                Smoke.Log($"bridge origin {e.Source} {core.Source}");
#endif
                if (e.Source != page || core.Source != page) return;
                string message = e.WebMessageAsJson;
                // Return from WebView2's callback before opening native dialogs.
                BeginInvoke(() => HandleMessage(message));
            };
            core.Navigate(page);
            Backup();
            midnight.Start();
        }
        catch (Exception ex)
        {
#if PLANNER_SMOKE
            Smoke.Fail(ex.ToString());
#else
            if (IsDisposed) return;
            if (ex is WebView2RuntimeNotFoundException)
            {
                if (Ask(Tr("需要 Microsoft Edge WebView2。打开微软官方下载页？",
                           "Microsoft Edge WebView2 is required. Open Microsoft's download page?")))
                    Process.Start(new ProcessStartInfo("https://developer.microsoft.com/microsoft-edge/webview2/") { UseShellExecute = true });
            }
            else MessageBox.Show(this, ex.Message, Title);
            Close();
#endif
        }
    }

    void Backup()
    {
        try { store.Backup(); backupFailed = false; }
        catch (Exception ex)
        {
            if (!backupFailed)
            {
                backupFailed = true;
                MessageBox.Show(this, Tr("自动备份失败。", "Backup failed.") + "\n" + ex.Message, Title);
            }
        }
    }

    void HandleMessage(string message)
    {
        if (IsDisposed) return;
        using var doc = JsonDocument.Parse(message);
        var body = doc.RootElement;
        int id = body.GetProperty("id").GetInt32();
        string Read(string key) => body.GetProperty(key).GetString() ?? throw new InvalidDataException();
        object? value = true;
        string? error = null;
        try
        {
            switch (Read("action"))
            {
                case "load": value = store.Load(); loaded = true; break;
                case "setting": store.Set(Read("name"), Read("value")); break;
                case "save":
                    store.Save(body.GetProperty("plans"), Read("countdown"), body.GetProperty("importing").GetBoolean());
                    backup.Stop(); backup.Start(); break;
                case "export":
                    using (var save = new SaveFileDialog { Filter = "JSON|*.json", DefaultExt = "json",
                        FileName = $"Monthly-plans-{DateTime.Today:yyyy-MM-dd}.json" })
                    {
                        if (save.ShowDialog(this) == DialogResult.OK) File.WriteAllText(save.FileName, Read("json"));
                    }
                    break;
                case "import":
                    using (var open = new OpenFileDialog { Filter = "JSON|*.json" })
                        value = open.ShowDialog(this) == DialogResult.OK ? File.ReadAllText(open.FileName) : "";
                    break;
                case "backups": Process.Start(new ProcessStartInfo(store.Backups) { UseShellExecute = true }); break;
                case "print": web.CoreWebView2.ShowPrintUI(); break;
                case "updates": _ = CheckUpdates(); break;
                case "flushed": flush?.TrySetResult(body.GetProperty("ok").GetBoolean()); return;
                default: throw new InvalidDataException("Unknown command.");
            }
        }
        catch (Exception ex) { error = ex.Message; }
        web.CoreWebView2.PostWebMessageAsJson(JsonSerializer.Serialize(new { id, value, error }));
    }

    bool Ask(string message) => MessageBox.Show(this, message, Title, MessageBoxButtons.YesNo,
        MessageBoxIcon.Question, MessageBoxDefaultButton.Button2) == DialogResult.Yes;

    async Task CheckUpdates()
    {
        if (checking || closing) return;
        checking = true;
        try
        {
            Text = Title + Tr(" · 正在检查更新…", " · Checking for updates…");
            var release = await WindowsUpdate.Check(stop.Token);
            if (closing || IsDisposed) return;
            if (Version.Parse(release.Version) <= Program.Version)
            {
                MessageBox.Show(this, Tr("已是最新版本。", "You're up to date."), Title);
                return;
            }
            if (!Ask(Tr($"发现新版 {release.Version}。下载并关闭月计划表以启动安装？",
                        $"Download {release.Version} and close Monthly Planner to start setup?"))) return;
            Text = Title + Tr(" · 正在下载更新…", " · Downloading update…");
            var path = await release.Download(stop.Token);
            if (closing || IsDisposed) return;
            Install = (release, path);
            Close();
        }
        catch (Exception ex)
        {
            if (!IsDisposed && !closing) MessageBox.Show(this,
                Tr("更新失败，当前版本未更改。", "Update failed. Your current version is unchanged.") + "\n" + ex.Message, Title);
        }
        finally { checking = false; if (!IsDisposed) Text = Title; }
    }

    async void ClosingWindow(object? sender, FormClosingEventArgs e)
    {
        if (allowClose || !loaded) return;
        e.Cancel = true;
        if (closing) return;
        closing = true;
        flush = new(TaskCreationOptions.RunContinuationsAsynchronously);
        bool saved = false;
        try
        {
            await web.ExecuteScriptAsync("""
                document.body.inert = true;
                window.flushPlanner().then(ok => window.chrome.webview.postMessage({action:'flushed',id:0,ok}));
                """);
            saved = await flush.Task.WaitAsync(TimeSpan.FromSeconds(10));
        }
        catch { /* Never silently discard edits if the renderer is unavailable. */ }
        if (!saved && (Install != null || !Ask(Tr("无法确认保存。放弃未保存的更改并退出？",
            "Cannot confirm save. Discard unsaved edits and quit?"))))
        {
            if (Install != null) MessageBox.Show(this, Tr("未能保存，已取消更新。", "Update canceled because saving failed."), Title);
            Install = null;
            closing = false;
            try { await web.ExecuteScriptAsync("document.body.inert=false"); } catch { }
            return;
        }
        Backup();
        allowClose = true;
        BeginInvoke(Close);
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing && !IsDisposed)
        {
            stop.Cancel();
            backup.Dispose();
            midnight.Dispose();
        }
        base.Dispose(disposing);
    }
#if PLANNER_SMOKE
    internal Task<string> Evaluate(string script) => web.ExecuteScriptAsync(script);
    internal bool Loaded => loaded;
#endif
}
