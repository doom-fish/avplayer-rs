import AVPlayerABI
import AVFoundation
import CoreMedia
import Foundation

struct PlayerInterstitialEventInfoPayload: AVPBridge {
    let identifier: String
    let time: TimePayload
    let date: String?
    let templateItemCount: Int
    let restrictions: UInt
    let resumptionOffset: TimePayload
    let playoutLimit: TimePayload
    let alignsStartWithPrimarySegmentBoundary: Bool
    let alignsResumptionWithPrimarySegmentBoundary: Bool
    let cue: String?
    let willPlayOnce: Bool
    let userDefinedAttributesValue: AVPBinaryValue?
    let assetListResponseValue: AVPBinaryValue?
    let timelineOccupancyRaw: Int?
    let supplementsPrimaryContent: Bool?
    let contentMayVary: Bool?
    let hasPrimaryItem: Bool
}

struct PlayerInterstitialMonitorStatePayload: AVPBridge {
    let events: [PlayerInterstitialEventInfoPayload]
    let currentEvent: PlayerInterstitialEventInfoPayload?
    let currentEventSkippableStateRaw: Int?
    let currentEventSkipControlLabel: String?
}

struct PlayerInterstitialMonitorEventPayload: AVPBridge {
    let event: String
    let interstitialEvent: PlayerInterstitialEventInfoPayload?
    let assetListResponseStatusRaw: Int?
    let skippableStateRaw: Int?
    let skipControlLabel: String?
    let errorMessage: String?
    let playoutTime: TimePayload?
    let didPlayEntireEvent: Bool?
}

class AVPPlayerInterstitialEventBox: NSObject {
    let event: AVPlayerInterstitialEvent

    init(event: AVPlayerInterstitialEvent) {
        self.event = event
    }
}

class AVPPlayerInterstitialEventMonitorBox: NSObject {
    let monitor: AVPlayerInterstitialEventMonitor

    init(monitor: AVPlayerInterstitialEventMonitor) {
        self.monitor = monitor
    }
}

final class AVPPlayerInterstitialEventControllerBox: AVPPlayerInterstitialEventMonitorBox {
    let controller: AVPlayerInterstitialEventController

    init(controller: AVPlayerInterstitialEventController) {
        self.controller = controller
        super.init(monitor: controller)
    }
}

final class InterstitialEventMonitorObserverBox: NSObject {
    private weak var monitor: AVPlayerInterstitialEventMonitor?
    private let callback: AVPValueCallback
    private let gate: AVPCallbackGate
    private var observers: [NSObjectProtocol] = []

    init(
        monitor: AVPlayerInterstitialEventMonitor,
        callback: @escaping AVPValueCallback,
        gate: AVPCallbackGate
    ) {
        self.monitor = monitor
        self.callback = callback
        self.gate = gate
        super.init()
        registerObservers(for: monitor)
    }

    deinit {
        dispose()
    }

    func dispose() {
        guard gate.close() else { return }
        observers.forEach(NotificationCenter.default.removeObserver)
        observers.removeAll()
        gate.finish()
    }

    private func registerObservers(for monitor: AVPlayerInterstitialEventMonitor) {
        let center = NotificationCenter.default
        observers.append(
            center.addObserver(
                forName: AVPlayerInterstitialEventMonitor.eventsDidChangeNotification,
                object: monitor,
                queue: nil
            ) { [weak self] _ in
                self?.send(
                    PlayerInterstitialMonitorEventPayload(
                        event: "events_did_change",
                        interstitialEvent: nil,
                        assetListResponseStatusRaw: nil,
                        skippableStateRaw: nil,
                        skipControlLabel: nil,
                        errorMessage: nil,
                        playoutTime: nil,
                        didPlayEntireEvent: nil
                    )
                )
            }
        )
        observers.append(
            center.addObserver(
                forName: AVPlayerInterstitialEventMonitor.currentEventDidChangeNotification,
                object: monitor,
                queue: nil
            ) { [weak self] _ in
                self?.send(
                    PlayerInterstitialMonitorEventPayload(
                        event: "current_event_did_change",
                        interstitialEvent: nil,
                        assetListResponseStatusRaw: nil,
                        skippableStateRaw: nil,
                        skipControlLabel: nil,
                        errorMessage: nil,
                        playoutTime: nil,
                        didPlayEntireEvent: nil
                    )
                )
            }
        )
        if #available(macOS 13.3, *) {
            observers.append(
                center.addObserver(
                    forName: AVPlayerInterstitialEventMonitor.assetListResponseStatusDidChangeNotification,
                    object: monitor,
                    queue: nil
                ) { [weak self] notification in
                    let userInfo = notification.userInfo
                    self?.send(
                        PlayerInterstitialMonitorEventPayload(
                            event: "asset_list_response_status_did_change",
                            interstitialEvent: (userInfo?[AVPlayerInterstitialEventMonitor.assetListResponseStatusDidChangeEventKey] as? AVPlayerInterstitialEvent).map(encodeInterstitialEventSummary),
                            assetListResponseStatusRaw: (userInfo?[AVPlayerInterstitialEventMonitor.assetListResponseStatusDidChangeStatusKey] as? NSNumber)?.intValue,
                            skippableStateRaw: nil,
                            skipControlLabel: nil,
                            errorMessage: (userInfo?[AVPlayerInterstitialEventMonitor.assetListResponseStatusDidChangeErrorKey] as? NSError)?.localizedDescription,
                            playoutTime: nil,
                            didPlayEntireEvent: nil
                        )
                    )
                }
            )
        }
        if #available(macOS 26.0, *) {
            observers.append(
                center.addObserver(
                    forName: AVPlayerInterstitialEventMonitor.currentEventSkippableStateDidChangeNotification,
                    object: monitor,
                    queue: nil
                ) { [weak self] notification in
                    let userInfo = notification.userInfo
                    self?.send(
                        PlayerInterstitialMonitorEventPayload(
                            event: "current_event_skippable_state_did_change",
                            interstitialEvent: (userInfo?[AVPlayerInterstitialEventMonitor.currentEventSkippableStateDidChangeEventKey] as? AVPlayerInterstitialEvent).map(encodeInterstitialEventSummary),
                            assetListResponseStatusRaw: nil,
                            skippableStateRaw: (userInfo?[AVPlayerInterstitialEventMonitor.currentEventSkippableStateDidChangeStateKey] as? NSNumber)?.intValue,
                            skipControlLabel: userInfo?[AVPlayerInterstitialEventMonitor.currentEventSkippableStateDidChangeSkipControlLabelKey] as? String,
                            errorMessage: nil,
                            playoutTime: nil,
                            didPlayEntireEvent: nil
                        )
                    )
                }
            )
            observers.append(
                center.addObserver(
                    forName: AVPlayerInterstitialEventMonitor.currentEventSkippedNotification,
                    object: monitor,
                    queue: nil
                ) { [weak self] notification in
                    let userInfo = notification.userInfo
                    self?.send(
                        PlayerInterstitialMonitorEventPayload(
                            event: "current_event_skipped",
                            interstitialEvent: (userInfo?[AVPlayerInterstitialEventMonitor.currentEventSkippedEventKey] as? AVPlayerInterstitialEvent).map(encodeInterstitialEventSummary),
                            assetListResponseStatusRaw: nil,
                            skippableStateRaw: nil,
                            skipControlLabel: nil,
                            errorMessage: nil,
                            playoutTime: nil,
                            didPlayEntireEvent: nil
                        )
                    )
                }
            )
            observers.append(
                center.addObserver(
                    forName: AVPlayerInterstitialEventMonitor.interstitialEventWasUnscheduledNotification,
                    object: monitor,
                    queue: nil
                ) { [weak self] notification in
                    let userInfo = notification.userInfo
                    self?.send(
                        PlayerInterstitialMonitorEventPayload(
                            event: "interstitial_event_was_unscheduled",
                            interstitialEvent: (userInfo?[AVPlayerInterstitialEventMonitor.interstitialEventWasUnscheduledEventKey] as? AVPlayerInterstitialEvent).map(encodeInterstitialEventSummary),
                            assetListResponseStatusRaw: nil,
                            skippableStateRaw: nil,
                            skipControlLabel: nil,
                            errorMessage: (userInfo?[AVPlayerInterstitialEventMonitor.interstitialEventWasUnscheduledErrorKey] as? NSError)?.localizedDescription,
                            playoutTime: nil,
                            didPlayEntireEvent: nil
                        )
                    )
                }
            )
            observers.append(
                center.addObserver(
                    forName: AVPlayerInterstitialEventMonitor.interstitialEventDidFinishNotification,
                    object: monitor,
                    queue: nil
                ) { [weak self] notification in
                    let userInfo = notification.userInfo
                    let playoutTime = (userInfo?[AVPlayerInterstitialEventMonitor.interstitialEventDidFinishPlayoutTimeKey] as? [String: Any])
                        .flatMap { dictionary -> TimePayload? in
                            let time = CMTimeMakeFromDictionary(dictionary as CFDictionary)
                            return time.isValid ? encodeTime(time) : nil
                        }
                    self?.send(
                        PlayerInterstitialMonitorEventPayload(
                            event: "interstitial_event_did_finish",
                            interstitialEvent: (userInfo?[AVPlayerInterstitialEventMonitor.interstitialEventDidFinishEventKey] as? AVPlayerInterstitialEvent).map(encodeInterstitialEventSummary),
                            assetListResponseStatusRaw: nil,
                            skippableStateRaw: nil,
                            skipControlLabel: nil,
                            errorMessage: nil,
                            playoutTime: playoutTime,
                            didPlayEntireEvent: (userInfo?[AVPlayerInterstitialEventMonitor.interstitialEventDidFinishDidPlayEntireEventKey] as? NSNumber)?.boolValue
                        )
                    )
                }
            )
        }
    }

    private func send(_ payload: PlayerInterstitialMonitorEventPayload) {
        gate.deliverValue(payload, to: callback)
    }
}

@_cdecl("av_player_interstitial_event_create_with_time")
public func av_player_interstitial_event_create_with_time(
    _ itemPtr: UnsafeMutableRawPointer,
    _ value: Int64,
    _ timescale: Int32,
    _ kind: Int32,
    _ outErrorMessage: UnsafeMutablePointer<UnsafeMutablePointer<AVPValue>?>?
) -> UnsafeMutableRawPointer? {
    guard #available(macOS 13.0, *) else {
        outErrorMessage?.pointee = ffiString("interstitial events require macOS 13.0 or later")
        return nil
    }
    let item = Unmanaged<AVPlayerItem>.fromOpaque(itemPtr).takeUnretainedValue()
    let event = AVPlayerInterstitialEvent(primaryItem: item, time: cmTime(value: value, timescale: timescale, kind: kind))
    return Unmanaged.passRetained(AVPPlayerInterstitialEventBox(event: event)).toOpaque()
}

@_cdecl("av_player_interstitial_event_release")
public func av_player_interstitial_event_release(_ eventPtr: UnsafeMutableRawPointer?) {
    guard let eventPtr else { return }
    Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).release()
}

@_cdecl("av_player_interstitial_event_info_value")
public func av_player_interstitial_event_info_value(
    _ eventPtr: UnsafeMutableRawPointer,
    _ outErrorMessage: UnsafeMutablePointer<UnsafeMutablePointer<AVPValue>?>?
) -> UnsafeMutablePointer<AVPValue>? {
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    do {
        return try avpEncodeValue(encodeInterstitialEventSummary(event))
    } catch {
        outErrorMessage?.pointee = ffiString(error.localizedDescription)
        return nil
    }
}

@_cdecl("av_player_interstitial_event_set_identifier")
public func av_player_interstitial_event_set_identifier(
    _ eventPtr: UnsafeMutableRawPointer,
    _ identifierPtr: UnsafePointer<AVPValue>
) {
    guard #available(macOS 13.0, *) else { return }
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    event.identifier = String(bridge: identifierPtr)
}

@_cdecl("av_player_interstitial_event_set_restrictions")
public func av_player_interstitial_event_set_restrictions(
    _ eventPtr: UnsafeMutableRawPointer,
    _ restrictions: UInt
) {
    guard #available(macOS 13.0, *) else { return }
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    event.restrictions = AVPlayerInterstitialEvent.Restrictions(rawValue: restrictions)
}

@_cdecl("av_player_interstitial_event_set_resumption_offset")
public func av_player_interstitial_event_set_resumption_offset(
    _ eventPtr: UnsafeMutableRawPointer,
    _ value: Int64,
    _ timescale: Int32,
    _ kind: Int32
) {
    guard #available(macOS 13.0, *) else { return }
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    event.resumptionOffset = cmTime(value: value, timescale: timescale, kind: kind)
}

@_cdecl("av_player_interstitial_event_set_playout_limit")
public func av_player_interstitial_event_set_playout_limit(
    _ eventPtr: UnsafeMutableRawPointer,
    _ value: Int64,
    _ timescale: Int32,
    _ kind: Int32
) {
    guard #available(macOS 13.0, *) else { return }
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    event.playoutLimit = cmTime(value: value, timescale: timescale, kind: kind)
}

@_cdecl("av_player_interstitial_event_set_aligns_start_with_primary_segment_boundary")
public func av_player_interstitial_event_set_aligns_start_with_primary_segment_boundary(
    _ eventPtr: UnsafeMutableRawPointer,
    _ enabled: Bool
) {
    guard #available(macOS 13.0, *) else { return }
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    event.alignsStartWithPrimarySegmentBoundary = enabled
}

@_cdecl("av_player_interstitial_event_set_aligns_resumption_with_primary_segment_boundary")
public func av_player_interstitial_event_set_aligns_resumption_with_primary_segment_boundary(
    _ eventPtr: UnsafeMutableRawPointer,
    _ enabled: Bool
) {
    guard #available(macOS 13.0, *) else { return }
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    event.alignsResumptionWithPrimarySegmentBoundary = enabled
}

@_cdecl("av_player_interstitial_event_set_cue")
public func av_player_interstitial_event_set_cue(
    _ eventPtr: UnsafeMutableRawPointer,
    _ cuePtr: UnsafePointer<AVPValue>
) {
    guard #available(macOS 13.0, *) else { return }
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    event.cue = interstitialCue(from: String(bridge: cuePtr))
}

@_cdecl("av_player_interstitial_event_set_will_play_once")
public func av_player_interstitial_event_set_will_play_once(
    _ eventPtr: UnsafeMutableRawPointer,
    _ enabled: Bool
) {
    guard #available(macOS 13.0, *) else { return }
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    event.willPlayOnce = enabled
}

@_cdecl("av_player_interstitial_event_set_timeline_occupancy")
public func av_player_interstitial_event_set_timeline_occupancy(
    _ eventPtr: UnsafeMutableRawPointer,
    _ rawValue: Int32
) {
    guard #available(macOS 15.0, *) else { return }
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    event.timelineOccupancy = rawValue == 1 ? .fill : .singlePoint
}

@_cdecl("av_player_interstitial_event_set_supplements_primary_content")
public func av_player_interstitial_event_set_supplements_primary_content(
    _ eventPtr: UnsafeMutableRawPointer,
    _ enabled: Bool
) {
    guard #available(macOS 15.0, *) else { return }
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    event.supplementsPrimaryContent = enabled
}

@_cdecl("av_player_interstitial_event_set_content_may_vary")
public func av_player_interstitial_event_set_content_may_vary(
    _ eventPtr: UnsafeMutableRawPointer,
    _ enabled: Bool
) {
    guard #available(macOS 15.0, *) else { return }
    let event = Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    event.contentMayVary = enabled
}

@_cdecl("av_player_interstitial_event_monitor_create")
public func av_player_interstitial_event_monitor_create(
    _ playerPtr: UnsafeMutableRawPointer,
    _ outErrorMessage: UnsafeMutablePointer<UnsafeMutablePointer<AVPValue>?>?
) -> UnsafeMutableRawPointer? {
    let player = Unmanaged<AVPlayer>.fromOpaque(playerPtr).takeUnretainedValue()
    let monitor = AVPlayerInterstitialEventMonitor(primaryPlayer: player)
    return Unmanaged.passRetained(AVPPlayerInterstitialEventMonitorBox(monitor: monitor)).toOpaque()
}

@_cdecl("av_player_interstitial_event_monitor_release")
public func av_player_interstitial_event_monitor_release(_ monitorPtr: UnsafeMutableRawPointer?) {
    guard let monitorPtr else { return }
    Unmanaged<AVPPlayerInterstitialEventMonitorBox>.fromOpaque(monitorPtr).release()
}

@_cdecl("av_player_interstitial_event_monitor_info_value")
public func av_player_interstitial_event_monitor_info_value(
    _ monitorPtr: UnsafeMutableRawPointer,
    _ outErrorMessage: UnsafeMutablePointer<UnsafeMutablePointer<AVPValue>?>?
) -> UnsafeMutablePointer<AVPValue>? {
    let monitor = Unmanaged<AVPPlayerInterstitialEventMonitorBox>.fromOpaque(monitorPtr).takeUnretainedValue().monitor
    do {
        return try avpEncodeValue(encodeInterstitialMonitorState(monitor))
    } catch {
        outErrorMessage?.pointee = ffiString(error.localizedDescription)
        return nil
    }
}

@_cdecl("av_player_interstitial_event_monitor_add_observer")
public func av_player_interstitial_event_monitor_add_observer(
    _ monitorPtr: UnsafeMutableRawPointer,
    _ callback: AVPValueCallback?,
    _ userData: UnsafeMutableRawPointer?,
    _ dropUserData: AVPDropCallback?,
    _ outErrorMessage: UnsafeMutablePointer<UnsafeMutablePointer<AVPValue>?>?
) -> UnsafeMutableRawPointer? {
    let gate = AVPCallbackGate(context: userData, release: dropUserData)
    guard let callback else {
        outErrorMessage?.pointee = ffiString("missing interstitial monitor observer callback")
        return nil
    }
    let monitor = Unmanaged<AVPPlayerInterstitialEventMonitorBox>.fromOpaque(monitorPtr).takeUnretainedValue().monitor
    let observer = InterstitialEventMonitorObserverBox(
        monitor: monitor,
        callback: callback,
        gate: gate
    )
    return Unmanaged.passRetained(observer).toOpaque()
}

@_cdecl("av_player_interstitial_event_monitor_observer_release")
public func av_player_interstitial_event_monitor_observer_release(_ observerPtr: UnsafeMutableRawPointer?) {
    guard let observerPtr else { return }
    let observer = Unmanaged<InterstitialEventMonitorObserverBox>.fromOpaque(observerPtr)
    observer.takeUnretainedValue().dispose()
    observer.release()
}

@_cdecl("av_player_interstitial_event_controller_create")
public func av_player_interstitial_event_controller_create(
    _ playerPtr: UnsafeMutableRawPointer,
    _ outErrorMessage: UnsafeMutablePointer<UnsafeMutablePointer<AVPValue>?>?
) -> UnsafeMutableRawPointer? {
    let player = Unmanaged<AVPlayer>.fromOpaque(playerPtr).takeUnretainedValue()
    let controller = AVPlayerInterstitialEventController(primaryPlayer: player)
    return Unmanaged.passRetained(AVPPlayerInterstitialEventControllerBox(controller: controller)).toOpaque()
}

@_cdecl("av_player_interstitial_event_controller_release")
public func av_player_interstitial_event_controller_release(_ controllerPtr: UnsafeMutableRawPointer?) {
    guard let controllerPtr else { return }
    Unmanaged<AVPPlayerInterstitialEventControllerBox>.fromOpaque(controllerPtr).release()
}

@_cdecl("av_player_interstitial_event_controller_info_value")
public func av_player_interstitial_event_controller_info_value(
    _ controllerPtr: UnsafeMutableRawPointer,
    _ outErrorMessage: UnsafeMutablePointer<UnsafeMutablePointer<AVPValue>?>?
) -> UnsafeMutablePointer<AVPValue>? {
    let controller = Unmanaged<AVPPlayerInterstitialEventControllerBox>.fromOpaque(controllerPtr).takeUnretainedValue().controller
    do {
        return try avpEncodeValue(encodeInterstitialMonitorState(controller))
    } catch {
        outErrorMessage?.pointee = ffiString(error.localizedDescription)
        return nil
    }
}

@_cdecl("av_player_interstitial_event_controller_set_events")
public func av_player_interstitial_event_controller_set_events(
    _ controllerPtr: UnsafeMutableRawPointer,
    _ eventPtrs: UnsafePointer<UnsafeMutableRawPointer?>?,
    _ count: Int,
    _ outErrorMessage: UnsafeMutablePointer<UnsafeMutablePointer<AVPValue>?>?
) -> Int32 {
    let controller = Unmanaged<AVPPlayerInterstitialEventControllerBox>.fromOpaque(controllerPtr).takeUnretainedValue().controller
    let events = (0..<count).compactMap { index -> AVPlayerInterstitialEvent? in
        guard let eventPtrs else { return nil }
        guard let eventPtr = eventPtrs[index] else { return nil }
        return Unmanaged<AVPPlayerInterstitialEventBox>.fromOpaque(eventPtr).takeUnretainedValue().event
    }
    guard events.count == count else {
        outErrorMessage?.pointee = ffiString("controller events list contained nil")
        return AVP_INVALID_ARGUMENT
    }
    controller.events = events
    return AVP_OK
}

@_cdecl("av_player_interstitial_event_controller_cancel_current_event_with_resumption_offset")
public func av_player_interstitial_event_controller_cancel_current_event_with_resumption_offset(
    _ controllerPtr: UnsafeMutableRawPointer,
    _ value: Int64,
    _ timescale: Int32,
    _ kind: Int32
) {
    let controller = Unmanaged<AVPPlayerInterstitialEventControllerBox>.fromOpaque(controllerPtr).takeUnretainedValue().controller
    controller.cancelCurrentEvent(withResumptionOffset: cmTime(value: value, timescale: timescale, kind: kind))
}

@_cdecl("av_player_interstitial_event_controller_skip_current_event")
public func av_player_interstitial_event_controller_skip_current_event(_ controllerPtr: UnsafeMutableRawPointer) {
    guard #available(macOS 26.0, *) else { return }
    let controller = Unmanaged<AVPPlayerInterstitialEventControllerBox>.fromOpaque(controllerPtr).takeUnretainedValue().controller
    controller.skipCurrentEvent()
}

@_cdecl("av_player_waiting_during_interstitial_event_reason")
public func av_player_waiting_during_interstitial_event_reason(
    _ outErrorMessage: UnsafeMutablePointer<UnsafeMutablePointer<AVPValue>?>?
) -> UnsafeMutablePointer<AVPValue>? {
    do {
        return try avpEncodeValue(AVPlayer.WaitingReason.interstitialEvent.rawValue)
    } catch {
        outErrorMessage?.pointee = ffiString(error.localizedDescription)
        return nil
    }
}

func encodeInterstitialEventSummary(_ event: AVPlayerInterstitialEvent) -> PlayerInterstitialEventInfoPayload {
    PlayerInterstitialEventInfoPayload(
        identifier: event.identifier,
        time: encodeTime(event.time),
        date: avpISO8601String(event.date),
        templateItemCount: event.templateItems.count,
        restrictions: event.restrictions.rawValue,
        resumptionOffset: encodeTime(event.resumptionOffset),
        playoutLimit: encodeTime(event.playoutLimit),
        alignsStartWithPrimarySegmentBoundary: {
            if #available(macOS 13.0, *) {
                return event.alignsStartWithPrimarySegmentBoundary
            }
            return false
        }(),
        alignsResumptionWithPrimarySegmentBoundary: {
            if #available(macOS 13.0, *) {
                return event.alignsResumptionWithPrimarySegmentBoundary
            }
            return false
        }(),
        cue: {
            if #available(macOS 13.0, *) {
                return interstitialCueString(event.cue)
            }
            return nil
        }(),
        willPlayOnce: {
            if #available(macOS 13.0, *) {
                return event.willPlayOnce
            }
            return false
        }(),
        userDefinedAttributesValue: avpPropertyValue(event.userDefinedAttributes),
        assetListResponseValue: {
            if #available(macOS 13.3, *) {
                return avpPropertyValue(event.assetListResponse)
            }
            return nil
        }(),
        timelineOccupancyRaw: {
            if #available(macOS 15.0, *) {
                return event.timelineOccupancy.rawValue
            }
            return nil
        }(),
        supplementsPrimaryContent: {
            if #available(macOS 15.0, *) {
                return event.supplementsPrimaryContent
            }
            return nil
        }(),
        contentMayVary: {
            if #available(macOS 15.0, *) {
                return event.contentMayVary
            }
            return nil
        }(),
        hasPrimaryItem: event.primaryItem != nil
    )
}

private func encodeInterstitialMonitorState(_ monitor: AVPlayerInterstitialEventMonitor) -> PlayerInterstitialMonitorStatePayload {
    PlayerInterstitialMonitorStatePayload(
        events: monitor.events.map(encodeInterstitialEventSummary),
        currentEvent: monitor.currentEvent.map(encodeInterstitialEventSummary),
        currentEventSkippableStateRaw: {
            if #available(macOS 26.0, *) {
                return monitor.currentEventSkippableState.rawValue
            }
            return nil
        }(),
        currentEventSkipControlLabel: {
            if #available(macOS 26.0, *) {
                return monitor.currentEventSkipControlLabel
            }
            return nil
        }()
    )
}

@available(macOS 13.0, *)
private func interstitialCueString(_ cue: AVPlayerInterstitialEvent.Cue) -> String {
    switch cue {
    case .noCue:
        return "no_cue"
    case .joinCue:
        return "join_cue"
    case .leaveCue:
        return "leave_cue"
    default:
        return cue.rawValue
    }
}

@available(macOS 13.0, *)
private func interstitialCue(from raw: String) -> AVPlayerInterstitialEvent.Cue {
    switch raw {
    case "no_cue":
        return .noCue
    case "join_cue":
        return .joinCue
    case "leave_cue":
        return .leaveCue
    default:
        return AVPlayerInterstitialEvent.Cue(rawValue: raw)
    }
}

extension PlayerInterstitialEventInfoPayload {
    var binaryValue: AVPBinaryValue {
        .array([
            identifier.binaryValue,
            time.binaryValue,
            date.binaryValue,
            templateItemCount.binaryValue,
            restrictions.binaryValue,
            resumptionOffset.binaryValue,
            playoutLimit.binaryValue,
            alignsStartWithPrimarySegmentBoundary.binaryValue,
            alignsResumptionWithPrimarySegmentBoundary.binaryValue,
            cue.binaryValue,
            willPlayOnce.binaryValue,
            userDefinedAttributesValue.binaryValue,
            assetListResponseValue.binaryValue,
            timelineOccupancyRaw.binaryValue,
            supplementsPrimaryContent.binaryValue,
            contentMayVary.binaryValue,
            hasPrimaryItem.binaryValue,
        ])
    }

    init(binaryValue: AVPBinaryValue) throws {
        self.init(
            identifier: try binaryValue.field(0),
            time: try binaryValue.field(1),
            date: try binaryValue.field(2),
            templateItemCount: try binaryValue.field(3),
            restrictions: try binaryValue.field(4),
            resumptionOffset: try binaryValue.field(5),
            playoutLimit: try binaryValue.field(6),
            alignsStartWithPrimarySegmentBoundary: try binaryValue.field(7),
            alignsResumptionWithPrimarySegmentBoundary: try binaryValue.field(8),
            cue: try binaryValue.field(9),
            willPlayOnce: try binaryValue.field(10),
            userDefinedAttributesValue: try binaryValue.field(11),
            assetListResponseValue: try binaryValue.field(12),
            timelineOccupancyRaw: try binaryValue.field(13),
            supplementsPrimaryContent: try binaryValue.field(14),
            contentMayVary: try binaryValue.field(15),
            hasPrimaryItem: try binaryValue.field(16)
        )
    }
}

extension PlayerInterstitialMonitorStatePayload {
    var binaryValue: AVPBinaryValue {
        .array([
            events.binaryValue,
            currentEvent.binaryValue,
            currentEventSkippableStateRaw.binaryValue,
            currentEventSkipControlLabel.binaryValue,
        ])
    }

    init(binaryValue: AVPBinaryValue) throws {
        self.init(
            events: try binaryValue.field(0),
            currentEvent: try binaryValue.field(1),
            currentEventSkippableStateRaw: try binaryValue.field(2),
            currentEventSkipControlLabel: try binaryValue.field(3)
        )
    }
}

extension PlayerInterstitialMonitorEventPayload {
    var binaryValue: AVPBinaryValue {
        .array([
            event.binaryValue,
            interstitialEvent.binaryValue,
            assetListResponseStatusRaw.binaryValue,
            skippableStateRaw.binaryValue,
            skipControlLabel.binaryValue,
            errorMessage.binaryValue,
            playoutTime.binaryValue,
            didPlayEntireEvent.binaryValue,
        ])
    }

    init(binaryValue: AVPBinaryValue) throws {
        self.init(
            event: try binaryValue.field(0),
            interstitialEvent: try binaryValue.field(1),
            assetListResponseStatusRaw: try binaryValue.field(2),
            skippableStateRaw: try binaryValue.field(3),
            skipControlLabel: try binaryValue.field(4),
            errorMessage: try binaryValue.field(5),
            playoutTime: try binaryValue.field(6),
            didPlayEntireEvent: try binaryValue.field(7)
        )
    }
}
