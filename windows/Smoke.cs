#if PLANNER_SMOKE
using System.Text.Json;

namespace MonthlyPlanner;

// Compiled only in a separate CI test build with an isolated profile.
static class Smoke
{
    static void Require(bool ok, string test)
    {
        if (!ok) throw new Exception("Failed: " + test);
    }

    public static void Log(string text) => File.AppendAllText("smoke.log", text + Environment.NewLine);
    public static void Fail(string error) { Log(error); Environment.Exit(1); }

    public static int Run()
    {
        try
        {
            Application.ThreadException += (_, e) => Fail(e.Exception.ToString());
            if (Environment.GetCommandLineArgs() is [_, string folder, string version])
            {
                var path = Path.Combine(folder, "windows-x64.json");
                var json = File.ReadAllText(path);
                var pub = Program.Resource("update-public.txt");
                var item = WindowsUpdate.Verify(json, pub);
                Require(item.Version == version, "release version");
                item.VerifyFile(Path.Combine(folder, "MonthlyPlanner-Windows-x64.exe"));
                try
                {
                    WindowsUpdate.Verify(json.Replace(item.Hash, new string('0', 64)), pub);
                    throw new Exception("Accepted tampered update");
                }
                catch (System.Security.Cryptography.CryptographicException) { }
                Log("PASS signed update, installer hash and tamper rejection");
                return 0;
            }

            var root = Directory.CreateTempSubdirectory("PlannerTest-").FullName;
            using (var store = new Store(root))
            using (var window = new PlannerWindow(store, root))
            {
                store.Set("language","en");
                store.Set("month","2028-02-01");
                var plans = JsonSerializer.Deserialize<JsonElement>("""
                    {"d2028-02-29":[{"text":"Sample","done":false,"minutes":90,"start":60,"end":150}]}
                    """);
                store.Save(plans, "2028-03-01", false);
                store.Save(plans, "2028-03-02", true);
                Require(Directory.GetFiles(store.Backups, "*-before-import-*.json").Length == 1, "pre-import snapshot");
                try { store.Save(plans,"2028-02-31",false); throw new Exception("Bad countdown accepted"); }
                catch (InvalidDataException) { }
                Log("PASS SQLite and pre-import backup");

                window.Shown += async (_, _) =>
                {
                    try
                    {
                        for (int i = 0; i < 150; i++)
                        {
                            await Task.Delay(200);
                            if (window.Loaded && await window.Evaluate("!document.body.inert") == "true") break;
                        }
                        if (!window.Loaded) Log(await window.Evaluate("[location.href, document.readyState, typeof window.plannerPost, typeof launch]"));
                        Require(window.Loaded, "WebView2 load");
                        var edited = await window.Evaluate("""
                            (() => {
                                if (document.body.inert || document.querySelector('#updates').textContent !== 'Check for Updates…') return false;
                                document.querySelector('[data-language="zh"]').click();
                                const day = document.querySelector('[data-id="d2028-02-29"]');
                                if (day.querySelector('textarea').value !== 'Sample' ||
                                    !day.querySelector('.elapsed').textContent.includes('02:30')) return false;
                                day.querySelector('input').click();
                                const week = document.querySelector('.note textarea');
                                week.value = '测试任务';
                                week.dispatchEvent(new Event('input', {bubbles:true}));
                                return day.querySelector('input').checked && document.querySelector('#updates').textContent.includes('检查更新');
                            })()
                            """);
                        Require(edited == "true", "calendar edit and language switch");
                        window.Close();
                    }
                    catch (Exception ex) { Fail(ex.ToString()); }
                };
                Application.Run(window);
            }
            using (var reopened = new Store(root))
            {
                var saved = JsonSerializer.SerializeToElement(reopened.Load());
                var rows = saved.GetProperty("plans");
                Require(reopened.Chinese && saved.GetProperty("countdown").GetString() == "2028-03-02", "settings");
                Require(rows.GetProperty("d2028-02-29")[0].GetProperty("done").GetBoolean(), "daily task");
                Require(rows.GetProperty("w2028-01-30")[0].GetProperty("text").GetString() == "测试任务", "weekly priority");
                var daily = Directory.GetFiles(reopened.Backups,"*.json").Single(f => !f.Contains("before-import"));
                using var snapshot = JsonDocument.Parse(File.ReadAllText(daily));
                Require(snapshot.RootElement.GetProperty("format").GetString() == "monthly-planner-v1", "JSON format");
            }
            Log("PASS WebView2, languages, edits, flush, reopen and backup");
            return 0;
        }
        catch (Exception ex) { Fail(ex.ToString()); return 1; }
    }
}
#endif
