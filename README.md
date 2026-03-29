# TASK MANAGER APP
This is a Task Management application built with Flutter and Java, designed to showcase a balance between clean architecture and a refined user experience. The project serves as a technical demonstration of modern mobile development practices, focusing on scalable state management, responsive UI components, and maintainable code structures.```

```
# Task Manager

## Overview

This workspace contains two applications:

- `Task Manager App Backend` — Java Spring Boot backend API
- `task_manager_app_Flutter` — Flutter frontend application

## Tech Stack

### Backend

- Java 17
- Spring Boot 4.0.5
- Spring Web MVC
- Spring Data JPA
- H2 embedded database similar to SQLite
- Lombok
- Maven wrapper (`mvnw` / `mvnw.cmd`)

### Frontend

- Flutter
- Dart
- Flutter widgets and services
- Supports mobile, web, and desktop targets depending on installed Flutter platforms

## Running the Backend

1. Open a terminal in `Task Manager App Backend`
2. Fetch dependencies and start the app with the Maven wrapper:

   - On Windows:
     ```powershell
     .\mvnw.cmd spring-boot:run
     ```

   - On macOS / Linux:
     ```bash
     ./mvnw spring-boot:run
     ```

3. The backend starts on `http://localhost:8080` by default.

### Build a jar and run manually

```bash
./mvnw clean package
java -jar target/TaskManagerApp-0.0.1-SNAPSHOT.jar
```

## Running the Flutter Frontend

1. Open a terminal in `task_manager_app_Flutter`
2. Install dependencies:

```bash
flutter pub get
```

3. Run the app on a connected device or supported target:

```bash
flutter run
```

4. To run specifically on web (Chrome):

```bash
flutter run -d chrome
```

5. To build a release bundle:

```bash
flutter build web
```

## Running with Docker

1. Make sure Docker is installed and running.
2. From the workspace root, start the services with compose:

```bash
docker compose up -d
```

3. The compose file exposes:

- Backend: `http://localhost:8080`
- Frontend: `http://localhost:3000`

4. If the images are not available locally, build them first:

```bash
docker build -t task-manager-backend "Task Manager App Backend"
docker build -t task-manager-frontend "task_manager_app_Flutter"
```

Then start compose again:

```bash
docker compose up -d
```

5. To stop and remove containers:

```bash
docker compose down
```

## Notes

- The backend uses `Task Manager App Backend/pom.xml` and the Spring Boot Maven wrapper, so a local JDK 17 installation is required.
- The frontend requires a working Flutter SDK and configured platform targets.
- A `docker-compose.yml` file exists in the workspace root, but it references prebuilt images and does not currently include local build contexts.

## Useful Paths

- Backend source: `Task Manager App Backend/src/main/java`
- Frontend source: `task_manager_app_Flutter/lib`

## Contact

For development questions, use the source files in each project subfolder and the respective platform tooling.

``
