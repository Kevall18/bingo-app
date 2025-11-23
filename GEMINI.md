# GEMINI.md - Flutter Project Configuration

This project is a cross-platform mobile application and website built using Flutter and Dart.

## Project Technologies
* **Framework:** Flutter
* **Language:** Dart
* **State Management:** Riverpod (Flutter Riverpod)
* **UI Toolkit:** Material Design
* **Networking:** http package
* **Database:** Firebase

## Development Principles
* **Code Style:** Follow the official Dart linting rules and best practices.
* **Architecture:** Implement the **Model-View-Controller (MVC)** pattern for clear separation of concerns, using Riverpod for the Controller layer.
  * **Model:** Data structures and service layer logic (`lib/src/services`, `lib/src/models`).
  * **View:** UI components (`lib/src/screens`, `lib/src/widgets`).
  * **Controller:** Business logic and state management (`lib/src/controllers`).
* **Testing:** All features should have corresponding unit tests.
* **Responsiveness:** Design widgets to be responsive across mobile devices (iOS and Android) and web.
* **Null Safety:** Ensure all code is sound null-safe.

## Gemini Directives
* **When asked for code:**
  * Provide complete, runnable, and well-commented code snippets.
  * Use `StatelessWidget` or `StatefulWidget` as appropriate, but **prioritize using `ConsumerWidget` or `ConsumerStatefulWidget` to interact with Riverpod**.
  * Prioritize clean and readable code.
  * Do not use legacy APIs.
* **When debugging:**
  * Analyze the provided code and error logs to identify the root cause.
  * Provide a clear explanation of the problem and a step-by-step solution.
* **When generating a feature:**
  * Create an appropriate MVC structure, including separate files for the **Service/Model**, **Controller** (Riverpod Provider), and **Screen/Widget (View)**.
  * Use a modular approach for the UI, state, and business logic.
* **When updating dependencies:**
  * Ensure `pubspec.yaml` is updated correctly to include the necessary Riverpod packages (e.g., `flutter_riverpod`).
  * Provide instructions for running `flutter pub get`.
* **When using external libraries:**
  * Use standard, well-maintained packages available on pub.dev.

## Context
* The project uses `http` for network requests. When providing examples, use this package.
* The project structure includes:
  * **View:** `lib/src/screens` and `lib/src/widgets`
  * **Controller:** `lib/src/controllers` (New)
  * **Model/Service:** `lib/src/services` (and ideally `lib/src/models`)
* When generating new files, follow this structure.