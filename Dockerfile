FROM maven:3.9.9-eclipse-temurin-21 AS build
WORKDIR /workspace
COPY pom.xml .
COPY src ./src
RUN mvn -B -DskipTests package

FROM eclipse-temurin:21-jre
WORKDIR /app
RUN groupadd --system --gid 10001 spring && useradd --system --uid 10001 --gid spring --home-dir /app spring
COPY --from=build /workspace/target/campushire-0.0.1-SNAPSHOT.jar /app/app.jar
RUN mkdir -p /app/data && chown -R spring:spring /app
VOLUME ["/app/data"]
USER spring
EXPOSE 8080
ENV JAVA_OPTS=""
ENTRYPOINT ["sh","-c","java $JAVA_OPTS -jar /app/app.jar"]
