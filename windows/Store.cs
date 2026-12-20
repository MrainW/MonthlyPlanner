using System.Globalization;
using System.Text.Json;
using Microsoft.Data.Sqlite;

namespace MonthlyPlanner;

sealed class Store : IDisposable
{
    readonly SqliteConnection db;
    readonly FileStream owner;
    readonly Dictionary<string,string> settings;
    Dictionary<string,string> lists;
    public string Backups { get; }
    public bool Chinese => settings.GetValueOrDefault("language",
        CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "zh" ? "zh" : "en") == "zh";
    string Target => settings.GetValueOrDefault("countdown", "");
    public DateTime LastBackup { get; private set; }

    public Store(string root)
    {
        Backups = Path.Combine(root, "Backups");
        Directory.CreateDirectory(Backups);
        owner = File.Open(Path.Combine(root, ".owner"), FileMode.OpenOrCreate, FileAccess.ReadWrite, FileShare.None);
        db = new(new SqliteConnectionStringBuilder {
            DataSource = Path.Combine(root, "planner.db"), Pooling = false
        }.ToString());
        try
        {
            db.Open();
            using var cmd = db.CreateCommand();
            cmd.CommandText = """
                PRAGMA synchronous=FULL;
                CREATE TABLE IF NOT EXISTS plans(id TEXT PRIMARY KEY,
                    items TEXT NOT NULL CHECK(json_valid(items) AND json_type(items)='array'));
                CREATE TABLE IF NOT EXISTS settings(name TEXT PRIMARY KEY, value TEXT NOT NULL);
                CREATE VIEW IF NOT EXISTS tasks AS
                    SELECT p.id AS list_id, j.key AS position, j.value ->> 'text' AS title,
                        j.value ->> 'done' AS done, j.value ->> 'start' AS start_minute,
                        j.value ->> 'end' AS end_minute, j.value ->> 'minutes' AS minutes
                    FROM plans p, json_each(p.items) j;
                """;
            cmd.ExecuteNonQuery();
            lists = Read("SELECT id, items FROM plans");
            settings = Read("SELECT name, value FROM settings");
        }
        catch { Dispose(); throw; }
    }

    Dictionary<string,string> Read(string sql)
    {
        using var cmd = db.CreateCommand();
        cmd.CommandText = sql;
        using var rows = cmd.ExecuteReader();
        var values = new Dictionary<string,string>();
        while (rows.Read()) values.Add(rows.GetString(0), rows.GetString(1));
        return values;
    }

    void Write(string sql, string key, string value, SqliteTransaction? transaction = null)
    {
        using var cmd = db.CreateCommand();
        cmd.Transaction = transaction;
        cmd.CommandText = sql;
        cmd.Parameters.AddWithValue("$id", key);
        if (sql.Contains("$value")) cmd.Parameters.AddWithValue("$value", value);
        cmd.ExecuteNonQuery();
    }

    const string Preference = "INSERT OR REPLACE INTO settings VALUES ($id,$value)";
    public void Set(string name, string value)
    {
        if (!(name == "language" && value is "zh" or "en" || name == "month" && DateValid(value)))
            throw new InvalidDataException("Invalid preference");
        Write(Preference, name, value);
        settings[name] = value;
    }

    static bool DateValid(string value) =>
        DateOnly.TryParseExact(value, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out _);

    object Plans() => lists.ToDictionary(p => p.Key, p => JsonSerializer.Deserialize<JsonElement>(p.Value));

    public object Load() => new {
        language = Chinese ? "zh" : "en",
        month = settings.GetValueOrDefault("month", ""), plans = Plans(), countdown = Target
    };

    public void Save(JsonElement plans, string target, bool importing)
    {
        if (target != "" && !DateValid(target)) throw new InvalidDataException("Invalid countdown");
        var next = new Dictionary<string,string>();
        foreach (var list in plans.EnumerateObject())
        {
            var id = list.Name;
            if (id.Length != 11 || id[0] is not ('d' or 'w') || !DateValid(id[1..]) ||
                list.Value.GetArrayLength() == 0) throw new InvalidDataException("Invalid list");
            foreach (var row in list.Value.EnumerateArray())
            {
                if (row.GetProperty("text").ValueKind != JsonValueKind.String ||
                    row.GetProperty("done").ValueKind is not (JsonValueKind.False or JsonValueKind.True) ||
                    row.GetProperty("minutes").GetInt64() < 0)
                    throw new InvalidDataException("Invalid task");
            }
            next.Add(id, list.Value.GetRawText());
        }
        if (importing && (lists.Count != 0 || Target != "")) Backup(true);
        using var tx = db.BeginTransaction();
        if (target != Target) Write(Preference, "countdown", target, tx);
        foreach (var id in lists.Keys.Except(next.Keys))
            Write("DELETE FROM plans WHERE id=$id", id, "", tx);
        foreach (var (id, value) in next)
            if (lists.GetValueOrDefault(id) != value)
                Write("INSERT OR REPLACE INTO plans VALUES ($id,$value)", id, value, tx);
        tx.Commit();
        lists = next;
        settings["countdown"] = target;
    }

    public void Backup(bool beforeImport = false)
    {
        var today = DateTime.Today;
        var suffix = beforeImport ? "-before-import-" + Guid.NewGuid().ToString("N") : "";
        var path = Path.Combine(Backups, today.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) + suffix + ".json");
        var temp = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
        try
        {
            File.WriteAllText(temp, JsonSerializer.Serialize(new {
                format = "monthly-planner-v1", plans = Plans(), countdown = Target
            }));
            File.Move(temp, path, true);
            if (!beforeImport) LastBackup = today;
        }
        finally { File.Delete(temp); }
    }

    public void Dispose() { db.Dispose(); owner.Dispose(); }
}
