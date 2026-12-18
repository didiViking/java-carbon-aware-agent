
FROM eclipse-temurin:17-jre

WORKDIR /app

COPY target/carbon-aware-java-0.1.0-SNAPSHOT.jar app.jar

COPY agents/opentelemetry-javaagent.jar agents/opentelemetry-javaagent.jar
COPY agents/retit-extension.jar agents/retit-extension.jar

EXPOSE 8080

ENTRYPOINT ["java", \
    "-javaagent:/app/agents/opentelemetry-javaagent.jar", \
    "-Dotel.javaagent.extensions=/app/agents/retit-extension.jar", \
    "-jar", "/app/app.jar"]

