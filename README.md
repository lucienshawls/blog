# Personal Blog

Powered by [Astro](https://astro.build/) and [Firefly](https://github.com/CuteLeaf/Firefly).

## 1. Blog Configurations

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
