# Use official SQL Server 2022 Linux image as the base image.
FROM mcr.microsoft.com/mssql/server:2022-latest

# Switch to root to install required tools and copy startup assets.
USER root

# Install dependencies and sqlpackage (used for bacpac import).
RUN apt-get update && \
    apt-get install -y --no-install-recommends bash curl unzip && \
    rm -rf /var/lib/apt/lists/* && \
    curl -L https://aka.ms/sqlpackage-linux -o /tmp/sqlpackage.zip && \
    mkdir -p /opt/sqlpackage && \
    unzip /tmp/sqlpackage.zip -d /opt/sqlpackage && \
    chmod +x /opt/sqlpackage/sqlpackage && \
    rm -f /tmp/sqlpackage.zip

# Add sqlpackage to $PATH so they can be used without pointing to the fullpath.
ENV PATH="$PATH:/opt/sqlpackage"
# Create and use /app as the working directory.
WORKDIR /app

# Copy bacpac into /app.
COPY ./backups/ExamsSystem.bacpac /app/ExamsSystem.bacpac

# Copy container startup bash script and make it executable.
COPY ./scripts/init-and-run.sh /usr/local/bin/init-and-run.sh
RUN chmod +x /usr/local/bin/init-and-run.sh

# Use non-root user for runtime.
USER mssql

# This entrypoint starts SQL Server, waits for startup, then runs bacpac import logic.
ENTRYPOINT ["bash", "/usr/local/bin/init-and-run.sh"]
