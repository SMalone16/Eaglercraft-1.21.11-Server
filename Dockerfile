FROM eclipse-temurin:25-jdk-jammy
WORKDIR /app
COPY . .
RUN chmod +x startup.sh
EXPOSE 25567
CMD ["bash", "-c", "echo Experimental migration requires a fresh Git checkout and the Codespaces lab launcher; see docs/MIGRATION-LAB.md; exit 1"]
