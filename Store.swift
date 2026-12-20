import Foundation
import SQLite3

struct PlannerError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

final class Store {
    let folder: URL
    let backups: URL
    private var db: OpaquePointer?
    private var cache: [String: String] = [:]
    private(set) var countdown = ""
    private var lockFD: Int32 = -1
    static let format = "monthly-planner-v1"

    init(_ folder: URL) throws {
        self.folder = folder
        backups = folder.appendingPathComponent("Backups", isDirectory: true)
        let fm = FileManager.default
        for url in [folder, backups] {
            try fm.createDirectory(at: url, withIntermediateDirectories: true,
                                   attributes: [.posixPermissions: 0o700])
        }
        lockFD = open(folder.appendingPathComponent(".owner").path, O_RDWR | O_CREAT, 0o600)
        guard lockFD >= 0, flock(lockFD, LOCK_EX | LOCK_NB) == 0 else {
            throw PlannerError("The planner database is in use or unavailable. / 数据库已打开或不可用。")
        }
        let url = folder.appendingPathComponent("planner.db")
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK
        else { throw error }
        sqlite3_busy_timeout(db, 2500)
        try exec("PRAGMA synchronous=FULL")
        try exec("""
        CREATE TABLE IF NOT EXISTS plans(
          id TEXT PRIMARY KEY, items TEXT NOT NULL CHECK(json_valid(items) AND json_type(items)='array')
        );
        CREATE TABLE IF NOT EXISTS settings(name TEXT PRIMARY KEY, value TEXT NOT NULL);
        CREATE VIEW IF NOT EXISTS tasks AS
          SELECT p.id AS list_id, j.key AS position, j.value ->> 'text' AS title,
            j.value ->> 'done' AS done, j.value ->> 'start' AS start_minute,
            j.value ->> 'end' AS end_minute, j.value ->> 'minutes' AS minutes
          FROM plans p, json_each(p.items) j;
        """)
        cache = try pairs("SELECT id, items FROM plans")
        countdown = try settings()["countdown"] ?? ""
    }
    deinit {
        if let db { sqlite3_close(db) }
        if lockFD >= 0 { close(lockFD) }
    }
    private var error: PlannerError { PlannerError(String(cString: sqlite3_errmsg(db))) }
    private func exec(_ sql: String) throws {
        if sqlite3_exec(db, sql, nil, nil, nil) != SQLITE_OK { throw error }
    }
    private func statement(_ sql: String) throws -> OpaquePointer {
        var result: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &result, nil) == SQLITE_OK, let result else { throw error }
        return result
    }
    private func execute(_ sql: String, _ args: [String]) throws {
        let s = try statement(sql)
        defer { sqlite3_finalize(s) }
        for (i,arg) in args.enumerated() {
            let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            guard sqlite3_bind_text(s, Int32(i+1), arg, -1, transient) == SQLITE_OK else { throw error }
        }
        guard sqlite3_step(s) == SQLITE_DONE else { throw error }
    }
    private func pairs(_ sql: String) throws -> [String:String] {
        let s = try statement(sql)
        defer { sqlite3_finalize(s) }
        var result: [String:String] = [:]
        while true {
            switch sqlite3_step(s) {
            case SQLITE_ROW:
                result[String(cString: sqlite3_column_text(s,0))] = String(cString: sqlite3_column_text(s,1))
            case SQLITE_DONE: return result
            default: throw error
            }
        }
    }
    private func transaction(_ changes: () throws -> Void) throws {
        try exec("BEGIN IMMEDIATE")
        do { try changes(); try exec("COMMIT") }
        catch { try? exec("ROLLBACK"); throw error }
    }
    func settings() throws -> [String:String] { try pairs("SELECT name,value FROM settings") }
    func set(_ name: String, _ value: String) throws {
        guard name == "month" || name == "language" else { throw PlannerError("Invalid preference") }
        try execute("INSERT OR REPLACE INTO settings VALUES (?,?)",[name,value])
    }
    func plans() throws -> [String:Any] {
        try cache.mapValues { try JSONSerialization.jsonObject(with: Data($0.utf8)) }
    }
    // Only rewrite changed lists, and publish the memory snapshot after SQLite commits.
    func save(_ incoming: [String:Any], countdown target: String? = nil, importing: Bool = false) throws {
        let nextTarget = target ?? countdown
        if nextTarget != countdown && !nextTarget.isEmpty {
            let date = DateFormatter()
            date.locale = Locale(identifier:"en_US_POSIX")
            date.timeZone = TimeZone(secondsFromGMT:0)
            date.dateFormat = "yyyy-MM-dd"
            guard let parsed = date.date(from:nextTarget), date.string(from:parsed) == nextTarget
            else { throw PlannerError("Invalid countdown date") }
        }
        var next = [String:String]()
        for (key, value) in incoming {
            guard key.range(of: #"^[dw]\d{4}-\d{2}-\d{2}$"#,options:.regularExpression) != nil,
                  let rows = value as? [[String:Any]], !rows.isEmpty,
                  rows.allSatisfy({ $0["text"] is String && $0["done"] is Bool && $0["minutes"] is NSNumber })
            else { throw PlannerError("Invalid task list") }
            let json = try JSONSerialization.data(withJSONObject: rows, options: [.sortedKeys])
            next[key] = String(decoding: json, as: UTF8.self)
        }
        guard cache != next || countdown != nextTarget else { return }
        if importing && (!cache.isEmpty || !countdown.isEmpty) { try backup(beforeImport: true) }
        try transaction {
            if countdown != nextTarget {
                try execute("INSERT OR REPLACE INTO settings VALUES ('countdown',?)",[nextTarget])
            }
            for k in cache.keys where next[k] == nil { try execute("DELETE FROM plans WHERE id=?",[k]) }
            for (k,v) in next where cache[k] != v {
                try execute("INSERT OR REPLACE INTO plans VALUES (?,?)",[k,v])
            }
        }
        cache = next
        countdown = nextTarget
    }
    func backup(beforeImport: Bool = false, at date: Date = Date()) throws {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier:"en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let suffix = beforeImport ? "-before-import-" + UUID().uuidString.prefix(8) : ""
        let file = backups.appendingPathComponent(formatter.string(from:date) + suffix + ".json")
        let output: [String:Any] = ["format": Self.format, "plans":try plans(), "countdown":countdown]
        try JSONSerialization.data(withJSONObject:output, options:[.sortedKeys,.prettyPrinted]).write(to:file,options:.atomic)
    }
}
