# syntax=docker/dockerfile:1.10
# check=error=true

# The two comments above are Docker directives. The first pins the Dockerfile
# syntax version, so a newer release can't add a check that fails the build
# without warning. The second makes any failed build check fail the build:
#  https://docs.docker.com/reference/build-checks/
# The error message from a failed check isn't very helpful. Run
# `docker build --check .` to see the details.

ARG UV_VERSION=0.13.9
ARG PNPM_VERSION=12.22.0

# When bumping pnpm, update all of these together:
#   - PNPM_VERSION above
#   - the image digest on this FROM line
#   - packageManager and devEngines.packageManager.version in package.json
FROM ghcr.io/pnpm/pnpm:${PNPM_VERSION}@sha256:81346f048d668195928d441b80efc0df300474ed8bf81789e4554ec0079079d0 AS frontend-deps

# Make build & post-install scripts behave as if we were in a CI environment (e.g. for logging verbosity purposes).
ARG CI=true

WORKDIR /app

# The pnpm image has no Node, so install the version from .nvmrc,
# the same file CI and the dev stage use.
COPY .nvmrc ./
RUN pnpm runtime set node "$(tr -d 'v \n' < .nvmrc)" -g

# Install front-end dependencies. There's no cache mount on the store here:
# the Node installed above lives in pnpm's store under /pnpm, and a cache
# mounted over /pnpm/store hides it from the packages' install scripts. Docker
# still reuses this layer until the files copied in change.
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile

FROM frontend-deps AS frontend

# Compile static files. The build config is copied here rather than in
# frontend-deps, so editing it doesn't reinstall every package.
COPY tsconfig.json webpack.config.js ./
COPY ./tbx/ ./tbx/
RUN pnpm run build:prod


FROM ghcr.io/astral-sh/uv:${UV_VERSION}@sha256:d3b601f0c7b118bc1753febf7c41cc80981df678445e0254284eecf84db79a7d AS uv-binary

# We use Debian rather than Alpine because Alpine uses a different C library
# (musl), which some Python packages don't support. The slim variant leaves out
# most system packages, so we install the ones we need below.
# Pinned to a particular version as requested by support team 6/10/25
FROM python:3.15-slim-trixie AS python-base

ARG UV_SYNC_ARGS="--no-dev"

# Install dependencies in a virtualenv
ENV VIRTUAL_ENV=/venv

# Create the unprivileged user with a fixed uid and gid, so the uv cache mounts
# below can be owned by it.
ARG UID=1000
ARG GID=1000
RUN groupadd --gid $GID tbx && useradd --uid $UID --gid $GID --create-home tbx \
    && mkdir /app $VIRTUAL_ENV && chown -R tbx /app $VIRTUAL_ENV

WORKDIR /app

# OS packages for every environment: build tools and libpq for Python packages
# that compile against them (psycopg also needs libpq at runtime), curl, git,
# and the image optimisers. The cache mounts keep apt's lists and downloads
# out of the image. `set -e` stops the build if any line fails, which a
# heredoc doesn't do on its own.
RUN --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    --mount=type=cache,target=/var/cache/apt,sharing=locked \
    <<EOF
    set -e
    apt-get --quiet --yes update
    apt-get --quiet --yes install --no-install-recommends \
        build-essential \
        curl \
        git \
        libpq-dev \
        jpegoptim pngquant gifsicle libjpeg-progs webp
    apt-get --quiet --yes autoremove
EOF

# Set default environment variables. They are used at build time and runtime.
# If you specify your own environment variables on Heroku or Dokku, they will
# override the ones set here. The ones below serve as sane defaults only.
#  * PATH - Make sure that uv is on the PATH, along with our venv
#  * PYTHONPATH - Makes the tbx package importable from any directory. It isn't
#    installed as a package (package = false in pyproject.toml).
#  * PYTHONUNBUFFERED - This is useful so Python does not hold any messages
#    from being output.
#    https://docs.python.org/3.9/using/cmdline.html#envvar-PYTHONUNBUFFERED
#    https://docs.python.org/3.9/using/cmdline.html#cmdoption-u
#  * DJANGO_SETTINGS_MODULE - default settings used in the container.
#  * PORT - default port used. Please match with EXPOSE so it works on Dokku.
#    Heroku will ignore EXPOSE and only set PORT variable. PORT variable is
#    read/used by Gunicorn.
#  * WEB_CONCURRENCY - number of workers used by Gunicorn. The variable is
#    read by Gunicorn.
#  * GUNICORN_CMD_ARGS - additional arguments to be passed to Gunicorn. This
#    variable is read by Gunicorn
ENV PATH=$VIRTUAL_ENV/bin:$PATH \
    PYTHONPATH=/app \
    UV_SYNC_ARGS=${UV_SYNC_ARGS} \
    UV_PROJECT_ENVIRONMENT=$VIRTUAL_ENV \
    UV_PYTHON_DOWNLOADS=never \
    UV_LINK_MODE=copy \
    UV_COMPILE_BYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    DJANGO_SETTINGS_MODULE=tbx.settings.production \
    PORT=8000 \
    WEB_CONCURRENCY=3 \
    GUNICORN_CMD_ARGS="-c gunicorn-conf.py --max-requests 1200 --max-requests-jitter 50 --access-logfile - --timeout 25"

# Make $BUILD_ENV available at runtime
ARG BUILD_ENV
ENV BUILD_ENV=${BUILD_ENV}


# Port exposed by this container. Should default to the port used by your WSGI
# server (Gunicorn). This is read by Dokku only. Heroku will ignore this.
EXPOSE 8000

# Install uv
COPY --from=uv-binary /uv /usr/local/bin/uv

USER tbx

# Install your app's Python requirements. The cache mount keeps uv's cache
# between builds and out of the image.
COPY --chown=tbx pyproject.toml uv.lock ./
RUN --mount=type=cache,id=uv-cache,target=/home/tbx/.cache/uv,uid=$UID,gid=$GID \
    uv sync --frozen ${UV_SYNC_ARGS}

# Load shortcuts. .bashrc links to the copy in /app/docker, so in the dev
# container, where ./docker is mounted, edits to it apply without a rebuild.
COPY --chown=tbx ./docker/bashrc.sh ./docker/bashrc.sh
RUN ln -sTf /app/docker/bashrc.sh /home/tbx/.bashrc


FROM python-base AS production

ARG UID
ARG GID
COPY --chown=$UID:$GID --from=frontend --link /app/tbx/static_compiled ./tbx/static_compiled

# Copy application code.
COPY --chown=tbx . .

# Collect static. This command will move static files from application
# directories and "static_compiled" folder to the main static directory that
# will be served by the WSGI server.
RUN SECRET_KEY=none python manage.py collectstatic --noinput --clear

# Run the WSGI server. It reads GUNICORN_CMD_ARGS, PORT and WEB_CONCURRENCY
# environment variable hence we don't specify a lot options below.
CMD ["gunicorn", "tbx.wsgi:application"]

# These steps won't be run on production.
# This stage branches from python-base (not production) so that local dev builds
# do not require the memory-intensive frontend webpack build — static files are
# served from the volume-mounted ./tbx directory at runtime anyway.
FROM python-base AS dev

# Swap user, so the following tasks can be run as root
USER root

# Install `psql`, useful for `manage.py dbshell`
RUN --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    --mount=type=cache,target=/var/cache/apt,sharing=locked \
    <<EOF
    set -e
    apt-get --quiet --yes update
    apt-get --quiet --yes install --no-install-recommends postgresql-client
    apt-get --quiet --yes autoremove
EOF

# Copy pnpm from the pinned frontend-deps stage so engineers can run pnpm
# commands in this container. It's a standalone binary, so it needs no Node.
# See https://pnpm.io/docker#adding-pnpm-to-your-own-image
COPY --from=frontend-deps /opt/pnpm /opt/pnpm
RUN for bin in pnpm pn pnpx pnx; do ln -s "/opt/pnpm/$bin" "/usr/local/bin/$bin"; done \
    && mkdir /pnpm && chown tbx:tbx /pnpm

# Restore user
USER tbx

# Same PNPM_HOME as the pnpm image in frontend-deps. The node_modules copied
# from there records /pnpm/store as its store. With any other store path,
# `pnpm install` or `pnpm add` deletes node_modules and downloads every package
# again. `pnpm runtime set node -g` puts its node in $PNPM_HOME/bin.
ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME/bin:$PATH"

# Install the Node version from .nvmrc through pnpm, as the frontend-deps stage does.
COPY --chown=tbx .nvmrc ./
RUN pnpm runtime set node "$(tr -d 'v \n' < .nvmrc)" -g && node --version

# Pull in the node modules for the frontend (from deps-only stage, no build needed)
ARG UID
ARG GID
COPY --chown=$UID:$GID --from=frontend-deps --link /app/node_modules ./node_modules

# do nothing forever - exec commands elsewhere
CMD ["tail", "-f", "/dev/null"]
