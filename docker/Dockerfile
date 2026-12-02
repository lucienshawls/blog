FROM node:24-trixie-slim

ARG HOST_UID=1000
ARG HOST_GID=1000

ARG BUILD_FINGERPRINT
LABEL blog.build-fingerprint="${BUILD_FINGERPRINT}"

WORKDIR /app

RUN npm install -g pnpm

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile \
    && chown -R "${HOST_UID}:${HOST_GID}" /app/node_modules

CMD ["pnpm", "build"]
