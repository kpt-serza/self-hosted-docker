FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends bash curl jq xmlstarlet tzdata \
    && rm -rf /var/lib/apt/lists/*
COPY fetcher.sh /usr/local/bin/fetcher.sh
RUN chmod 755 /usr/local/bin/fetcher.sh
ENTRYPOINT ["/usr/local/bin/fetcher.sh"]
