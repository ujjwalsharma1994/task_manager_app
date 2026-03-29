# Use lightweight JDK
FROM eclipse-temurin:17-jdk-alpine

# App directory
WORKDIR /app

# Copy jar
COPY target/TaskManagerAppBackend-0.0.1-SNAPSHOT.jar app.jar

# Expose port
EXPOSE 8080

# Run app
ENTRYPOINT ["java", "-jar", "app.jar"]