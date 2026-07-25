# syntax=docker/dockerfile:1

# Stage 1: prepare the static site artifacts
FROM alpine:3.20 AS builder

WORKDIR /app

COPY index.html ./
COPY assets ./assets

RUN test -s index.html \
    && test -d assets \
    && mkdir -p /site \
    && cp -r index.html assets /site/

# Stage 2: serve the app with a small production web server
FROM nginx:1.27-alpine AS runtime

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /site/ /usr/share/nginx/html/

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1/ >/dev/null || exit 1

CMD ["nginx", "-g", "daemon off;"]
