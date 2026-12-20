import Foundation

@main
struct StoreTests {
    static func main() throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer {try? FileManager.default.removeItem(at:tmp)}
        let root = tmp.appendingPathComponent("Planner")
        let sample: [String:Any] = [
            "w2027-01-03":[["text":"每周目标 🌱", "done":false, "minutes":0]],
            "d2027-01-05":[["text":"Read 'notes'", "done":true, "minutes":120, "start":1380, "end":60]]
        ]
        func check(_ value: [String:Any], _ expected:[String:Any]) throws {
            let lhs = try JSONSerialization.data(withJSONObject:value,options:[.sortedKeys])
            let rhs = try JSONSerialization.data(withJSONObject:expected,options:[.sortedKeys])
            precondition(lhs==rhs)
        }
        do {
            let store=try Store(root)
            try check(store.plans(),[:])
            try store.save(sample)
            try store.save(sample,countdown:"2028-02-29")
            do {
                try store.save([:],countdown:"2027-02-29")
                fatalError("Invalid countdown was accepted")
            } catch { try check(store.plans(),sample) }
            try store.set("language","zh")
            try store.backup()
            do {
                try store.save(["bad":"bad"])
                fatalError("Invalid snapshot was accepted")
            } catch { try check(store.plans(),sample) }
            do {
                _ = try Store(root)
                fatalError("Database did not reject concurrent writers")
            } catch {}
        }
        do {
            let store=try Store(root)
            try check(store.plans(),sample)
            let prefs=try store.settings()
            precondition(prefs["language"]=="zh")
            precondition(store.countdown=="2028-02-29")
            let all=try FileManager.default.contentsOfDirectory(at:store.backups,includingPropertiesForKeys:nil)
            let json=try JSONSerialization.jsonObject(with:Data(contentsOf:all[0])) as! [String:Any]
            let restored=try Store(tmp.appendingPathComponent("Restored"))
            try restored.save(json["plans"] as! [String:Any],countdown:json["countdown"] as? String,importing:true)
            precondition(restored.countdown=="2028-02-29")
            try check(restored.plans(),sample)
            try restored.save([:],importing:true)
            let safety=try FileManager.default.contentsOfDirectory(at:restored.backups,includingPropertiesForKeys:nil)
            precondition(safety.count==1 && safety[0].lastPathComponent.contains("before-import"))
            try check(restored.plans(),[:])
            precondition(restored.countdown=="2028-02-29")
            try restored.save([:],countdown:"")
            let cleared = try restored.settings()
            precondition(restored.countdown.isEmpty && cleared["countdown"]=="")
            if let qa=CommandLine.arguments.dropFirst().first {
                let fixture=try JSONSerialization.jsonObject(with:Data(contentsOf:URL(fileURLWithPath:qa))) as! [String:Any]
                try restored.save(fixture["plans"] as! [String:Any],importing:true)
                try check(restored.plans(),fixture["plans"] as! [String:Any])
            }
        }
        print("PASS: empty start, transaction, preferences, countdown, reopen, writer lock, daily backup, restore, pre-import snapshot, deletion.")
    }
}
