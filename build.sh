#!/bin/sh -eu

IMAGE=champsim:dev

if ! docker image inspect "${IMAGE}" > /dev/null 2>&1; then
    cat <<EOF | docker build -t "$IMAGE" -f- ./
    FROM ubuntu:24.04

    RUN --mount=type=cache,target=/var/cache/apt \
        --mount=type=cache,target=/var/lib/apt \
        apt-get update && \
        apt-get install -y --no-install-recommends \
            build-essential ccache g++ git curl zip unzip tar \
            ca-certificates pkg-config python3 libfmt-dev
EOF
fi


if [ ! -d vcpkg_installed ]; then
    git submodule update --init
fi

GID=$(id -g)
UID=$(id -u)

docker run -i --rm \
    --mount type=bind,source="${PWD}",target=/workdir \
    -e "CCACHE_DIR=.ccache" \
    -e "CXX=ccache g++ -static" \
    -w /workdir \
    -u "${UID}:${GID}" \
    "$IMAGE" \
    bash -s <<EOF

if [ ! -d vcpkg_installed ]; then
    vcpkg/bootstrap-vcpkg.sh
    vcpkg/vcpkg install
fi

$@

EOF
