//
//  StatusBarItem.swift
//  QuickRecorder
//
//  Created by apple on 2024/4/16.
//

import SwiftUI

class PopoverState: ObservableObject {
    static let shared = PopoverState()
    @Published var isShowing: Bool = false
    @Published var isPaused: Bool = false
}

struct StatusBarItem: View {
    @State private var deviceWindowIsShowing = true
    @State private var isMainMenuShowing = false
    @State private var isHovering = false
    @State private var recordingLength = "00:00"
    //@State private var isPassed = SCContext.isPaused
    @StateObject private var popoverState = PopoverState.shared
    //@NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @AppStorage("miniStatusBar") private var miniStatusBar: Bool = false
    //@AppStorage("highlightMouse") private var highlightMouse: Bool = false
    private var appDelegate = AppDelegate.shared
    
    private func stopRecording() {
        if SCContext.streamType == .idevice {
            AVOutputClass.shared.stopRecording()
        } else {
            SCContext.stopRecording()
        }
    }
    
    private func toggleDeviceWindow() {
        DispatchQueue.main.async {
            if deviceWindow.isVisible { deviceWindow.close() } else { deviceWindow.orderFront(nil) }
            deviceWindowIsShowing = deviceWindow.isVisible
        }
    }
    
    var body: some View {
        HStack(spacing: 0) {
            if SCContext.streamType != nil {
                ZStack {
                    Rectangle()
                        .fill(Color.mypurple)
                        .shadow(color: .black.opacity(0.3), radius: 4)
                        .cornerRadius(4)
                    HStack(spacing: 4) {
                        if miniStatusBar {
                            if isHovering {
                                Button(action: stopRecording, label: {
                                    ZStack {
                                        Image(systemName: "circle.fill")
                                            .font(.system(size: 10))
                                            .foregroundStyle(.red)
                                            .frame(width: 10, alignment: .center)
                                        Image(systemName: "stop.circle.fill")
                                            .font(.system(size: 16))
                                            .foregroundStyle(.white)
                                            .frame(width: 16, alignment: .center)
                                    }
                                }).buttonStyle(.plain)
                                .statusBarTarget("stop", action: stopRecording)
                                if SCContext.streamType != .idevice {
                                    Button(action: {
                                        SCContext.pauseRecording()
                                    }, label: {
                                        Image(systemName: popoverState.isPaused ? "play.circle.fill" : "pause.circle.fill")
                                            .font(.system(size: 16))
                                            .foregroundStyle(.white)
                                            .frame(width: 16, alignment: .center)
                                    }).buttonStyle(.plain)
                                    .statusBarTarget("pause") { SCContext.pauseRecording() }
                                } else {
                                    Button(action: toggleDeviceWindow, label: {
                                        Image(systemName: "eye.circle.fill")
                                            .font(.system(size: 16))
                                            .foregroundStyle(.white)
                                            .frame(width: 16, alignment: .center)
                                            .opacity(deviceWindowIsShowing ? 1 : 0.7)
                                    }).buttonStyle(.plain)
                                    .statusBarTarget("device", action: toggleDeviceWindow)
                                }
                                if SCContext.streamType != .systemaudio && SCContext.streamType != .idevice && SCContext.streamType != .window {
                                    Button(action:{
                                        popoverState.isShowing = true
                                    }, label: {
                                        Image(systemName: "camera.circle.fill")
                                            .font(.system(size: 16))
                                            .foregroundStyle(.white)
                                            .frame(width: 16, alignment: .center)
                                    }).buttonStyle(.plain)
                                    .statusBarTarget("camera") { popoverState.isShowing = true }
                                }
                            } else {
                                Text(recordingLength)
                                    .foregroundStyle(.white)
                                    .font(.system(size: 15).monospaced())
                                    .offset(x: 0.5)
                            }
                        } else {
                            Group {
                                Button(action: stopRecording, label: {
                                    ZStack {
                                        Image(systemName: "circle.fill")
                                            .font(.system(size: 10))
                                            .foregroundStyle(.red)
                                            .frame(width: 10, alignment: .center)
                                        Image(systemName: "stop.circle.fill")
                                            .font(.system(size: 16))
                                            .foregroundStyle(.white)
                                            .frame(width: 16, alignment: .center)
                                    }
                                }).buttonStyle(.plain)
                                .statusBarTarget("stop", action: stopRecording)
                                if SCContext.streamType != .idevice {//&& SCContext.streamType != .systemaudio {
                                    Button(action: {
                                        SCContext.pauseRecording()
                                    }, label: {
                                        Image(systemName: popoverState.isPaused ? "play.circle.fill" : "pause.circle.fill")
                                            .font(.system(size: 16))
                                            .foregroundStyle(.white)
                                            .frame(width: 16, alignment: .center)
                                    }).buttonStyle(.plain)
                                    .statusBarTarget("pause") { SCContext.pauseRecording() }
                                }
                                Text(recordingLength)
                                    .foregroundStyle(.white)
                                    .font(.system(size: 15).monospaced())
                                    .offset(x: 0.5)
                            }
                        }
                    }
                }
                .padding([.leading,.trailing], 4)
                .popover(isPresented: $popoverState.isShowing, arrowEdge: .bottom) {
                    CameraPopoverView(closePopover: { popoverState.isShowing = false })
                }
                .onReceive(updateTimer) { t in
                    recordingLength = SCContext.getRecordingLength()
                    let timePassed = Date.now.timeIntervalSince(SCContext.startTime ?? t)
                    if SCContext.autoStop != 0 && timePassed / 60 >= CGFloat(SCContext.autoStop) { SCContext.stopRecording() }
                    if let visible = statusBarItem.button?.window?.occlusionState.contains(.visible) {
                        if visible { NSApp.windows.first(where: { $0.title == "Recording Controller".local })?.close(); return }
                        if SCContext.streamType != nil  && !visible && !(NSApp.windows.first(where: { $0.title == "Recording Controller".local })?.isVisible ?? false) {
                            guard let screen = SCContext.getScreenWithMouse() else { return }
                            let width = getStatusBarWidth()
                            let wX = (screen.frame.width - width) / 2
                            let contentView = NSHostingView(rootView: StatusBarItem())
                            contentView.frame = NSRect(x: wX, y: screen.visibleFrame.maxY, width: width, height: 24)
                            controlPanel.setFrame(contentView.frame, display: true)
                            controlPanel.contentView = contentView
                            controlPanel.makeKeyAndOrderFront(nil)
                        }
                    }
                }
                if !miniStatusBar {
                    if SCContext.streamType != .systemaudio {
                        if SCContext.streamType != .idevice {
                            Button(action:{
                                popoverState.isShowing = true
                            }, label: {
                                ZStack {
                                    Rectangle()
                                        .fill(SCContext.isCameraRunning() ? Color.mygreen : .gray)
                                        .shadow(color: .black.opacity(0.3), radius: 4)
                                        .cornerRadius(4)
                                    Image("camera")
                                        .foregroundStyle(.white)
                                }.frame(width: 36).padding([.leading,.trailing], 4)
                            }).buttonStyle(.plain)
                            .statusBarTarget("camera") { popoverState.isShowing = true }
                        } else {
                            Button(action: toggleDeviceWindow, label: {
                                ZStack {
                                    Rectangle()
                                        .fill(deviceWindow.isVisible ? Color.myblue : .gray.opacity(0.7))
                                        .shadow(color: .black.opacity(0.3), radius: 4)
                                        .cornerRadius(4)
                                    Image(systemName: "apps.ipad")
                                        .font(.system(size: 16))
                                        .foregroundStyle(.white)
                                }.frame(width: 36).padding([.leading,.trailing], 4)
                            })
                            .buttonStyle(.plain)
                            .statusBarTarget("device", action: toggleDeviceWindow)
                        }
                    }
                }
            } else if ud.bool(forKey: "showMenubar") {
                Button(action: {
                    popoverState.isShowing = true
                }, label: {
                    ZStack {
                        Color.white.opacity(0.0001)
                        Image(systemName: "dot.circle.and.hand.point.up.left.fill")
                            .font(.system(size: 14, weight: .medium))
                            .offset(y: 1)
                    }
                })
                .buttonStyle(.plain)
                .statusBarTarget("menu") { popoverState.isShowing = true }
                .popover(isPresented: $popoverState.isShowing, arrowEdge: .bottom) {
                    if #available(macOS 13, *) {
                        ContentViewNew().onAppear{ closeAllWindow() }
                    } else {
                        ContentView(fromStatusBar: true)
                            .onAppear{
                                closeAllWindow()
                                if isMacOS12 { NSApp.activate(ignoringOtherApps: true) }
                            }
                    }
                }
            }
        }
        .onTapGesture {}
        // A click that misses every control: in the mini bar, show or hide its buttons,
        // in case the menu bar doesn't send hover events either.
        .statusBarTarget("background") {
            if miniStatusBar && SCContext.streamType != nil { isHovering.toggle() }
        }
        .onHover { hovering in
            isHovering = hovering
            hideMousePointer = hovering
            hideScreenMagnifier = hovering
        }
    }
}

func updateStatusBar() {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
        if SCContext.streamType == nil && !ud.bool(forKey: "showMenubar") {
            statusBarItem.isVisible = false
            return
        }
        guard let button = statusBarItem.button else { return }
        //let width = SCContext.streamType == nil ? 36 : ((SCContext.streamType == .idevice || SCContext.streamType == .systemaudio) ? 138 : 158)
        let iconView = NSHostingView(rootView: StatusBarItem()
            .padding(.top, isMacOS14 ? -2 : -1)
            .environment(\.isInStatusItem, true))
        iconView.frame = NSRect(x: 0, y: 1, width: getStatusBarWidth(), height: isMacOS14 ? 22 : 21)
        button.subviews = [iconView]
        button.frame = iconView.frame
        button.setAccessibilityLabel("QuickRecorder")
        StatusBarClickRouter.shared.attach(button: button, hostingView: iconView)
        statusBarItem.isVisible = true
    }
}

// MARK: - Clicks in the menu bar on macOS 27

/// On macOS 27 the menu bar hands every click on a status item to its NSStatusBarButton,
/// as an event placed at the item's center, so the SwiftUI buttons inside the item never
/// fire. The status button's action instead runs the control under the real pointer,
/// which each control in the item registers here with `statusBarTarget`.
final class StatusBarClickRouter: NSObject {
    static let shared = StatusBarClickRouter()

    struct Target {
        let token: UUID
        var frame: CGRect
        var action: () -> Void
    }

    private var targets: [String: Target] = [:]
    private weak var hostingView: NSView?
    private var monitor: Any?

    func attach(button: NSStatusBarButton, hostingView: NSView) {
        guard #available(macOS 27, *) else { return }
        targets = [:]
        self.hostingView = hostingView
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp]) { [weak self] event in
            guard let self, let view = self.hostingView, let window = view.window, event.window === window else { return event }
            // Swallow both halves of the click so nothing else in the menu bar handles it.
            if event.type == .leftMouseUp { self.click(in: view, window: window) }
            return nil
        }
    }

    func register(id: String, token: UUID, frame: CGRect, action: @escaping () -> Void) {
        targets[id] = Target(token: token, frame: frame, action: action)
    }

    func unregister(id: String, token: UUID) {
        if targets[id]?.token == token { targets[id] = nil }
    }

    private func click(in view: NSView, window: NSWindow) {
        // The event's own location is the item's center, so read where the pointer really is.
        // The item is one row high, so only the horizontal position decides which control was hit.
        let x = view.convert(window.convertPoint(fromScreen: NSEvent.mouseLocation), from: nil).x
        let hit = targets.values
            .filter { $0.frame.minX <= x && x <= $0.frame.maxX }
            .min { $0.frame.width < $1.frame.width }
        hit?.action()
    }
}

private struct IsInStatusItemKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var isInStatusItem: Bool {
        get { self[IsInStatusItemKey.self] }
        set { self[IsInStatusItemKey.self] = newValue }
    }
}

private struct StatusBarTarget: ViewModifier {
    let id: String
    let action: () -> Void
    @Environment(\.isInStatusItem) private var isInStatusItem
    @State private var token = UUID()

    func body(content: Content) -> some View {
        content.background(
            GeometryReader { geometry in
                Color.clear
                    .onAppear { register(geometry.frame(in: .global)) }
                    .onChange(of: geometry.frame(in: .global)) { register($0) }
                    .onDisappear {
                        if isInStatusItem { StatusBarClickRouter.shared.unregister(id: id, token: token) }
                    }
            }
        )
    }

    private func register(_ frame: CGRect) {
        guard isInStatusItem else { return }
        StatusBarClickRouter.shared.register(id: id, token: token, frame: frame, action: action)
    }
}

extension View {
    /// Makes this control clickable when it sits in the menu bar status item on macOS 27.
    func statusBarTarget(_ id: String, action: @escaping () -> Void) -> some View {
        modifier(StatusBarTarget(id: id, action: action))
    }
}
