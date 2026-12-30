# Project communication

Keep answers short and direct. Explain only what the user asks about in plain language.

# Dart class style

Always use the following member order when creating or editing Dart classes, including test classes.

1. Properties (fields, getters, and setters)
2. Constructors and related factory methods
3. All other methods

# Feature architecture

Always follow these four layers when creating or changing features under `lib/features/<feature>/`.

- **Domain** (`domain/`) contains only immutable Dart data models such as `Task`, `Session`, and `TrackingState`. Keep business logic, Flutter, and storage code out of this layer.
- **View model** (`view_model/`) owns state, business rules, and change notifications. Put state changes such as `AddTask` and `DeleteTask` in `commands/`. Put read-only operations such as `ListTasks` and reports in `queries/`. Queries must never change state, save data, or notify listeners.
- **Data** (`data/`) defines repository interfaces such as `TaskRepository` and their implementations. Keep serialization, local storage, SQLite, and remote API calls here. Inject repositories into view models through their interfaces.
- **Presentation** (`presentation/`) handles widgets, navigation, dialogs, and local UI state. Send commands and read results through the view model. Never access repositories or storage directly from widgets.
