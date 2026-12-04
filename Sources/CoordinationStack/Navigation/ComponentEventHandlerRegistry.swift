import SwiftUI


struct ComponentEventHandlerRegistry: Sendable, Equatable {
    
    typealias EventHandler = @MainActor (ComponentEvent, NavigateProxy) -> Void
    
    // NOTE: It is safe to mark this property as nonisolated(unsafe) since:
    // 1. EventHandler will be accessed only on MainActor
    // 2. New key-value pairs will be added only on MainActor
    // 3. keys are Sendable and can be accessed/changed
    private nonisolated(unsafe) var registry: [ObjectIdentifier : EventHandler] = [:]
    
    @MainActor
    func canHandleEvent<Event: ComponentEvent>(_ event: Event) -> Bool {
        registry[ObjectIdentifier(Event.self)] != nil
    }
    
    @MainActor
    func handleEvent<Event: ComponentEvent>(_ event: Event, using navigate: NavigateProxy) {
        if let dedicatedHandler = registry[ObjectIdentifier(Event.self)] {
            dedicatedHandler(event, navigate)
        } else {
            assertionFailure("""
            ⚠️ Unhandled component event \(String(describing: event)). Use view modifier to navigation events:
            <view>.handleComponentEvent(for: \(String(describing: Event.self)).self) { event, navigate in
                switch event {
                    
                }
            }
            
            """)
        }
    }
    
    @MainActor
    mutating func support<Event: ComponentEvent>(event: Event.Type, _ handler: @escaping EventHandler) {
        registry[ObjectIdentifier(Event.self)] = handler
    }
    
    mutating func merger(_ other: Self) {
        registry.merge(other.registry, uniquingKeysWith: { current, _ /*new*/ in current })
    }
    
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.registry.keys == rhs.registry.keys
    }
}

extension ComponentEventHandlerRegistry {
    static let unhandled = ComponentEventHandlerRegistry()
}

extension EnvironmentValues {
    @Entry var componentEventHandlerRegistry: ComponentEventHandlerRegistry = .unhandled
}


struct _ComponentEventHandlerModifier<Event: ComponentEvent>: ViewModifier {
    
    let handleComponentEvent: @MainActor (ComponentEvent, NavigateProxy) -> Void
    
    func body(content: Content) -> some View {
        content
            .transformEnvironment(\.componentEventHandlerRegistry) { eventHandler in
                eventHandler.support(event: Event.self, handleComponentEvent)
            }
            .transformPreference(NestedComponentEventHandlerRegistryKey.self) { preference in
                preference.support(event: Event.self, handleComponentEvent)
            }
    }
}


public extension View {
    /// Handles every ``ComponentEvent`` of the given type emitted by views inside the stack.
    ///
    /// A reusable view reports *what happened* with ``EmitsNavigationEvent/after(event:)``.
    /// The screen that owns it decides *where to go*:
    ///
    /// ```swift
    /// // In a reusable row
    /// navigate.after(event: RowEvent.selected(item.id))
    ///
    /// // In the screen that shows the rows
    /// .handleComponentEvent(for: RowEvent.self) { event, navigate in
    ///     switch event {
    ///     case .selected(let id):
    ///         navigate.global(destination: AppDestination.item(id), style: .push)
    ///     }
    /// }
    /// ```
    ///
    /// The handler can be attached above or inside a ``CoordinationStack``, with the same rules as
    /// ``/CoordinationStack/SwiftUICore/View/navigateGlobalDestination(for:_:)``.
    /// Events of a type with no handler trigger an assertion in debug builds.
    ///
    /// - Parameters:
    ///   - eventType: The event type to handle.
    ///   - eventHandler: Called with the event and a ``Navigation`` value to open global destinations.
    func handleComponentEvent<Event: ComponentEvent>(
        for eventType: Event.Type,
        _ eventHandler: @escaping @MainActor (Event, any Navigation) -> Void
    ) -> some View {
        modifier(_ComponentEventHandlerModifier<Event>(handleComponentEvent: { event, navigate in
            if let event = event as? Event {
                eventHandler(event, navigate)
            } else {
                assertionFailure("""
                ⚠️ Component event type mismatch. 
                Expected: \(String(describing: Event.self)) 
                Received: \(String(describing: type(of: event)))
                """)
            }
        }))
    }
}

enum NestedComponentEventHandlerRegistryKey: PreferenceKey {
    static let defaultValue: ComponentEventHandlerRegistry = .unhandled
    
    static func reduce(value: inout ComponentEventHandlerRegistry, nextValue: () -> ComponentEventHandlerRegistry) {
        value.merger(nextValue())
    }
}
