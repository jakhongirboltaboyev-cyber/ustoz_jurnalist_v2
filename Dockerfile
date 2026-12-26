# syntax=docker/dockerfile:1
FROM debian:bookworm-slim AS flutter-build
ARG FLUTTER_VERSION=3.47.2
ARG FLUTTER_REVISION=d3b14c876900e553bc736ca19295fc09e3853e8e
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git gzip tar unzip xz-utils python3 libglu1-mesa && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git /opt/flutter && test "$(git -C /opt/flutter rev-parse HEAD)" = "$FLUTTER_REVISION"
# Verify and seed the universal Gradle artifact before the first Flutter command.
# This script affects only the disposable build-stage SDK, never the runtime.
COPY scripts/bootstrap_flutter_gradle.py /tmp/bootstrap_flutter_gradle.py
RUN python3 /tmp/bootstrap_flutter_gradle.py /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN flutter config --no-analytics
WORKDIR /src
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get --enforce-lockfile
COPY config/release.public.json ./config/release.public.json
COPY lib ./lib
COPY web ./web
COPY assets ./assets
COPY data/uzbek_language ./data/uzbek_language
COPY language_data ./language_data
COPY scripts/prepare_web_release.py /tmp/prepare_web_release.py
RUN flutter build web --release --dart-define=USTOZ_VARIANT=miniapp --no-web-resources-cdn --dart-define-from-file=config/release.public.json && python3 /tmp/prepare_web_release.py build/web

FROM python:3.12-slim-bookworm AS runtime
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/* && useradd --create-home --uid 10001 app
WORKDIR /app
COPY backend/requirements.lock.txt backend/requirements-cloud.txt ./backend/
RUN pip install --no-cache-dir -r backend/requirements-cloud.txt
COPY assets/news ./assets/news
COPY backend/*.py ./backend/
COPY backend/mini.sql backend/mini_catalog.json ./backend/
COPY backend/migrations ./backend/migrations
COPY alembic.ini ./
COPY scripts/render_start.sh ./scripts/render_start.sh
COPY --from=flutter-build /src/build/web ./build/web
USER app
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s CMD ["python", "-m", "backend.container_health"]
CMD ["sh", "scripts/render_start.sh"]
