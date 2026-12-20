import AppKit
import WebKit
import UniformTypeIdentifiers
#if !QA
import Sparkle
#endif

@main
@MainActor
final class Planner: NSObject, NSApplicationDelegate, NSWindowDelegate, WKUIDelegate, WKNavigationDelegate, WKScriptMessageHandlerWithReply {
    private var window: NSWindow!
    private var web: WKWebView!
    private var store: Store!
    private var lang = "en"
    private var backupTimer: Timer?
    private var dailyTimer: Timer?
    private var terminating = false
    private var ready = false
    private var backupFailure = false
    #if !QA
    // Keep a single controller even when the menu is rebuilt after a language change.
    private lazy var updates = SPUStandardUpdaterController(
        startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    #endif
    private var name: String { "Monthly Planner" }
    private func tr(_ zh:String, _ en:String) -> String { lang == "zh" ? zh : en }

    static func main() {
        let app = NSApplication.shared
        let controller = Planner()
        app.setActivationPolicy(.regular)
        app.delegate = controller
        withExtendedLifetime(controller) { app.run() }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            #if QA
            let root = FileManager.default.temporaryDirectory.appendingPathComponent("MonthlyPlanner-QA",isDirectory:true)
            #else
            let root = try FileManager.default.url(for:.applicationSupportDirectory,in:.userDomainMask,appropriateFor:nil,create:true).appendingPathComponent(name,isDirectory:true)
            #endif
            store = try Store(root)
            lang = try store.settings()["language"] ?? "en"
            makeMenu()
            let config = WKWebViewConfiguration()
            config.websiteDataStore = .nonPersistent()
            config.userContentController.addScriptMessageHandler(self,contentWorld:.page,name:"planner")
            web = WKWebView(frame:.zero, configuration:config)
            web.navigationDelegate = self
            web.uiDelegate = self
            web.allowsBackForwardNavigationGestures = false
            let frame = NSScreen.main?.visibleFrame ?? NSMakeRect(0,0,1440,900)
            window = NSWindow(contentRect: NSMakeRect(0,0,min(frame.width-30,1550),min(frame.height-75,985)),
                styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
            window.title = name
            window.contentMinSize = NSSize(width:700,height:470)
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.contentView = web
            window.center()
            window.setFrameAutosaveName("PlannerMain")
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps:true)
            try loadPage()
            backup()
            scheduleDay()
        } catch {
            NSAlert(error:error).runModal()
            NSApp.terminate(nil)
        }
    }
    private func loadPage() throws {
        guard let page = Bundle.main.url(forResource:"Planner",withExtension:"html") else { throw PlannerError("Missing Planner.html") }
        ready = false
        web.loadHTMLString(try String(contentsOf:page,encoding:.utf8),baseURL:nil)
    }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy)->Void) {
        decisionHandler(navigationAction.request.url?.absoluteString == "about:blank" ? .allow : .cancel)
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        do { try loadPage() } catch { NSAlert(error:error).runModal() }
    }

    private func makeMenu() {
        let bar = NSMenu()
        func menu(_ title:String) -> NSMenu {
            let item=NSMenuItem()
            bar.addItem(item)
            let m=NSMenu(title:title)
            item.submenu=m
            return m
        }
        let app=menu(name)
        app.addItem(withTitle:tr("关于 ","About ")+name,action:#selector(NSApplication.orderFrontStandardAboutPanel(_:)),keyEquivalent:"")
        #if !QA
        let check = app.addItem(withTitle:tr("检查更新…","Check for Updates…"),
            action:#selector(SPUStandardUpdaterController.checkForUpdates(_:)),keyEquivalent:"")
        check.target = updates
        #endif
        app.addItem(.separator())
        app.addItem(withTitle:tr("隐藏 ","Hide ")+name,action:#selector(NSApplication.hide(_:)),keyEquivalent:"h")
        app.addItem(withTitle:tr("退出 ","Quit ")+name,action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        let file=menu(tr("文件","File"))
        func command(_ m:NSMenu,_ title:String,_ action:String,_ key:String) {
            let item=m.addItem(withTitle:title,action:#selector(invoke(_:)),keyEquivalent:key)
            item.target=self
            item.representedObject=action
        }
        command(file,tr("导入备份…","Import Backup…"),"restore","o")
        command(file,tr("导出全部计划…","Export All Plans…"),"save","s")
        command(file,tr("在访达中显示备份","Show Backups in Finder"),"backups","")
        command(file,tr("显示数据库","Show Database in Finder"),"database","")
        file.addItem(.separator())
        command(file,tr("打印…","Print…"),"print","p")
        file.addItem(withTitle:tr("关闭窗口","Close Window"),action:#selector(NSWindow.performClose(_:)),keyEquivalent:"w")
        let edit=menu(tr("编辑","Edit"))
        for (zh,en,selector,key) in [("撤销","Undo","undo:","z"),("重做","Redo","redo:","Z"),("剪切","Cut","cut:","x"),("复制","Copy","copy:","c"),("粘贴","Paste","paste:","v"),("全选","Select All","selectAll:","a")] {
            edit.addItem(withTitle:tr(zh,en),action:NSSelectorFromString(selector),keyEquivalent:key)
        }
        let view=menu(tr("月历","Calendar"))
        command(view,tr("今天","Today"),"today","t")
        command(view,tr("上个月","Previous Month"),"prev","[")
        command(view,tr("下个月","Next Month"),"next","]")
        let win=menu(tr("窗口","Window"))
        win.addItem(withTitle:tr("最小化","Minimize"),action:#selector(NSWindow.performMiniaturize(_:)),keyEquivalent:"m")
        win.addItem(withTitle:tr("缩放","Zoom"),action:#selector(NSWindow.performZoom(_:)),keyEquivalent:"")
        NSApp.windowsMenu=win
        NSApp.mainMenu=bar
    }
    @objc private func invoke(_ sender:NSMenuItem) {
        guard let action=sender.representedObject as? String else { return }
        if action=="database" { NSWorkspace.shared.activateFileViewerSelecting([store.folder.appendingPathComponent("planner.db")]);return }
        guard ready else { return }
        web.evaluateJavaScript("if(!dialog.open) document.getElementById('\(action)').click()")
    }

    private func backup() {
        do { try store.backup(); backupFailure=false }
        catch {
            if !backupFailure {
                backupFailure=true
                let alert=NSAlert(error:error)
                alert.messageText=tr("自动备份失败，请检查磁盘空间","Backup failed. Check available disk space.")
                alert.beginSheetModal(for:window)
            }
        }
    }
    private func scheduleDay() {
        dailyTimer?.invalidate()
        let now=Date(), calendar=Calendar.current
        let next=calendar.date(byAdding:.day,value:1,to:calendar.startOfDay(for:now))!
        dailyTimer=Timer.scheduledTimer(withTimeInterval:max(1,next.timeIntervalSince(now)+1),repeats:false){ [weak self] _ in
            MainActor.assumeIsolated { self?.backup(); self?.scheduleDay() }
        }
    }
    private func afterWrite() {
        backupTimer?.invalidate()
        backupTimer=Timer.scheduledTimer(withTimeInterval:2,repeats:false){ [weak self] _ in
            MainActor.assumeIsolated { self?.backup() }
        }
    }
    private func printPage() {
        let info=NSPrintInfo.shared.copy() as! NSPrintInfo
        info.orientation = .landscape
        info.horizontalPagination = .fit
        info.verticalPagination = .automatic
        info.leftMargin=22;info.rightMargin=22;info.topMargin=22;info.bottomMargin=22
        let operation=web.printOperation(with:info)
        operation.view?.frame=NSRect(origin:.zero,size:info.imageablePageBounds.size)
        operation.runModal(for:window,delegate:nil,didRun:nil,contextInfo:nil)
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        guard message.frameInfo.isMainFrame, let body=message.body as? [String:Any],
              let action=body["action"] as? String else { replyHandler(nil,"Invalid message");return }
        do {
            switch action {
            case "load":
                let prefs=try store.settings()
                ready=true
                replyHandler(["language":lang,"month":prefs["month"] ?? "","plans":try store.plans(),"countdown":store.countdown],nil)
            case "setting":
                guard let key=body["name"] as? String,let value=body["value"] as? String else { throw PlannerError("Invalid setting") }
                try store.set(key,value)
                if key=="language" { lang=value;makeMenu() }
                replyHandler(true,nil)
            case "save":
                guard let plans=body["plans"] as? [String:Any] else { throw PlannerError("Invalid plans") }
                try store.save(plans,countdown:body["countdown"] as? String,importing:body["importing"] as? Bool == true)
                afterWrite()
                replyHandler(true,nil)
            case "export":
                guard let text=body["json"] as? String else { throw PlannerError("Missing backup data") }
                let p=NSSavePanel()
                let f=DateFormatter();f.dateFormat="yyyy-MM-dd"
                p.nameFieldStringValue=tr("全部月计划-","Monthly-plans-")+f.string(from:Date())+".json"
                p.allowedContentTypes=[.json]
                p.beginSheetModal(for:window){ result in
                    guard result == .OK,let url=p.url else {replyHandler(false,nil);return}
                    do { try Data(text.utf8).write(to:url,options:.atomic);replyHandler(true,nil) }
                    catch {replyHandler(nil,error.localizedDescription)}
                }
            case "import":
                let p=NSOpenPanel()
                p.allowedContentTypes=[.json];p.allowsMultipleSelection=false
                p.beginSheetModal(for:window){ result in
                    guard result == .OK,let url=p.url else {replyHandler("",nil);return}
                    do {replyHandler(try String(contentsOf:url,encoding:.utf8),nil)}
                    catch {replyHandler(nil,error.localizedDescription)}
                }
            case "backups": NSWorkspace.shared.open(store.backups);replyHandler(true,nil)
            case "print": printPage();replyHandler(true,nil)
            default: throw PlannerError("Unknown command")
            }
        } catch { replyHandler(nil,error.localizedDescription) }
    }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message:String,
                 initiatedByFrame frame:WKFrameInfo,completionHandler:@escaping ()->Void) {
        let a=NSAlert();a.messageText=message
        a.beginSheetModal(for:window){ _ in completionHandler() }
    }
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message:String,
                 initiatedByFrame frame:WKFrameInfo,completionHandler:@escaping (Bool)->Void) {
        let a=NSAlert();a.messageText=message
        a.addButton(withTitle:tr("继续","Continue"));a.addButton(withTitle:tr("取消","Cancel"))
        a.beginSheetModal(for:window){ result in completionHandler(result == .alertFirstButtonReturn) }
    }
    func windowShouldClose(_ sender:NSWindow) -> Bool { NSApp.terminate(nil);return false }
    func applicationShouldTerminate(_ sender:NSApplication) -> NSApplication.TerminateReply {
        guard ready else {return .terminateNow}
        if terminating {return .terminateLater}
        terminating=true
        web.callAsyncJavaScript("return await window.flushPlanner()",arguments:[:],in:nil,in:.page) { [weak self] result in
            guard let self else {return}
            var quit = (try? result.get() as? Bool) == true
            if !quit {
                let alert=NSAlert()
                alert.messageText=self.tr("无法确认保存。建议返回并导出备份。","Save could not be confirmed. Return and export a backup.")
                alert.addButton(withTitle:self.tr("返回","Return"))
                alert.addButton(withTitle:self.tr("放弃未保存的修改","Discard Unsaved Changes"))
                quit=alert.runModal() == .alertSecondButtonReturn
            }
            if quit { self.backupTimer?.invalidate();self.backup() }
            self.terminating=false
            sender.reply(toApplicationShouldTerminate:quit)
        }
        return .terminateLater
    }
}
