# Personal Blog

Powered by [Astro](https://astro.build/) and [Firefly](https://github.com/CuteLeaf/Firefly).

## 1. Blog Configurations

This repository is configured as **Evermore**, Lucien's personal blog, at [blog.hwpo.top](https://blog.hwpo.top). The site metadata, theme, favicon, logo, and enabled pages are configured in [siteConfig.ts](src/config/siteConfig.ts); the profile name, avatar, and social links are in [profileConfig.ts](src/config/profileConfig.ts).

### Homepage and navigation

- The homepage uses the banner wallpaper layout. Its title, rotating subtitles, and GitHub, email, and RSS links are set in [backgroundWallpaper.ts](src/config/backgroundWallpaper.ts).
- The site uses custom light and dark logos and favicons. The source assets are in `public/assets/images/logo/` and `public/favicon/`.
- The site language defaults to Simplified Chinese. Friends, guestbook, dynamic, and bookmark-navigation pages are enabled; projects, gallery, media-tracking pages, and sponsorship are disabled in [siteConfig.ts](src/config/siteConfig.ts).

### Dynamic and comments

- The dynamic page reads from the Memos instance at `https://memos.hwpo.top`, filtered to `users/lucienshawls`. These settings are in [dynamicConfig.ts](src/config/dynamicConfig.ts). The Memos instance must allow cross-origin requests from the blog.
- Artalk is the active comment system, configured with `https://artalk.hwpo.top/` in [commentConfig.ts](src/config/commentConfig.ts). Comments are enabled for dynamic entries in [dynamicConfig.ts](src/config/dynamicConfig.ts).

The music player and its navbar, sidebar, and floating-lyrics entry points are currently disabled in [musicConfig.ts](src/config/musicConfig.ts) and [sidebarConfig.ts](src/config/sidebarConfig.ts).

## 2. Start Writing

## 3. Set Up Environment

### Local Clone

[Install pnpm](https://pnpm.io/installation), then run:

```shell
pnpm install --frozen-lockfile
```

You don't need to worry about version compatibility, as the required versions are specified in [package.json](package.json).

### Local Clone (Dev Container)

A [devcontainer.json](.devcontainer/devcontainer.json) configuration is provided. Reopen the project in the Dev Container, and the development environment will be configured automatically.

### Remote Setup (GitHub Codespaces)

Open this repository in [GitHub Codespaces](https://github.com/codespaces). Once the Codespace is ready, the environment will be set up automatically.

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/lucienshawls/blog)

## 4. Run Development Server

Start the development server with the following command, and it will be available at [http://localhost:4321](http://localhost:4321):

```shell
pnpm dev
```

## 5. Build Blog Website

### Using pnpm

Run:

```shell
pnpm build
```

### Using Docker

Run:

```shell
./docker/build.sh
```

The script builds the Docker image if necessary, then uses it to build the blog website.

_Note 1_: You can change the `IMAGE_NAME` variable in [docker/build.sh](docker/build.sh) if you prefer a different image name.

_Note 2_: The script checks whether any of these files have changed since the last Docker image build:

- [docker/Dockerfile](docker/Dockerfile)
- [package.json](package.json)
- [pnpm-lock.yaml](pnpm-lock.yaml)
- [pnpm-workspace.yaml](pnpm-workspace.yaml)

To force a rebuild of the Docker image, run:

```shell
./docker/build.sh --rebuild
```
