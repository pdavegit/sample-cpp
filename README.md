# sample-cpp

C++ JSON pretty-printer that uses Boost, RapidJSON, and log4cxx.

The same formatter is available in two ways:

- An HTTP service that accepts raw JSON in a POST body and returns pretty-printed JSON.
- A command-line program that reads gzip-compressed JSON and writes pretty-printed JSON. Plain JSON files are not valid CLI input.

Both paths reject a UTF-8 BOM, preserve duplicate object keys in source order, and cap input at 1 MiB (decompressed size for the CLI).

## Setup

```sh
git clone --recurse-submodules https://github.com/pdavegit/sample-cpp.git
cd sample-cpp
git submodule update --init
```

The FastCGI handler depends on the `src/thirdparty/Fastcgi-Daemon` submodule.

## HTTP service

Build the Ubuntu 24.04 images and run the FastCGI app:

```sh
cd src
docker build -t prashantdave/ubuntu-cpp-env:24.04 -f Dockerfile-ubuntu-cpp-env.build .
docker build -t prashantdave/ubuntu-cpp-fcgi-env:24.04 -f Dockerfile-ubuntu-cpp-fcgi-env.build .
docker build -t prashantdave/ubuntu-cpp-fcgi:24.04 -f Dockerfile-ubuntu-cpp-fcgi-app.build .
docker run -p 8001:8001 -t prashantdave/ubuntu-cpp-fcgi:24.04
```

`docker run` stays in the foreground. In another terminal, POST JSON to `/json` with `Content-Type: application/json`. The handler accepts POST only, rejects bodies larger than 1 MiB, and returns HTTP 400 for invalid JSON:

```sh
curl -sS http://127.0.0.1:8001/json \
  -H 'Content-Type: application/json' \
  --data-binary '{"program":"main","purpose":"docker test"}'
```

The service returns:

```json
{
    "program": "main",
    "purpose": "docker test"
}
```

The same request can use the sample gzip file:

```sh
gzip -dc input.json.gz | curl -sS http://127.0.0.1:8001/json \
  -H 'Content-Type: application/json' --data-binary @-
```

## Command-line program

The CLI reads a gzip file, not plain JSON.

On Ubuntu, install the native build packages:

```sh
sudo apt-get update
sudo apt-get install -y \
  g++ \
  make \
  libboost-dev \
  libboost-iostreams-dev \
  libboost-program-options-dev \
  liblog4cxx-dev \
  rapidjson-dev \
  zlib1g-dev
```

Then build and run:

```sh
cd src
make -f Makefile.tests main_app
./main_app --input input.json.gz --output output.json
```

`output.json` matches the pretty-printed sample above.

A container build of the CLI is also available:

```sh
cd src
docker build -t sample-cpp-cli -f Dockerfile.ubuntu .
```

## Tests

```sh
cd src
make -f Makefile.tests test
```

This builds and runs:

- Boost.Test cases for `JsonPrinter` and logger setup, including NUL-safe parse, UTF-8 validation, number-text fidelity, oversized input, and a two-translation-unit ODR link
- CLI tests for help (real binary name), required options, gzip pretty-print, invalid JSON, missing-file vs gzip errors, option errors, a 1 MiB size cap, a missing logger config, and an unwritable output path
- Packaging checks for Jenkins submodule init, env-then-app image builds, the FastCGI submodule pin, the 1 MiB nginx body cap, header split, and gcov-free release flags
- FastCGI handler tests that start a private daemon and cover POST, method, size, content-type, and parse errors

Unit and CLI tests need the packages above, plus Boost.Test:

```sh
sudo apt-get install -y libboost-test-dev
```

Handler tests also need nginx, curl, sudo, and a FastCGI daemon install at `/usr/app`. On Ubuntu, from the repository root, install the extra packages and build the daemon from the submodule:

```sh
sudo apt-get install -y \
  nginx \
  curl \
  autoconf \
  automake \
  libtool \
  pkg-config \
  libfcgi-dev \
  libxml2-dev \
  libboost-thread-dev \
  libboost-regex-dev

sudo mkdir -p /usr/app
sudo chown "$USER:$USER" /usr/app
cd src/thirdparty/Fastcgi-Daemon
autoreconf -i
./configure --prefix=/usr/app
make
make install
```

If `fastcgi-daemon2`, nginx, or curl is missing, the handler target prints a skip message and the rest of the suite still runs.

## Other images

Alpine CLI images and the Jenkins image are built from the Dockerfiles in `src/`. `src/Makefile.docker` builds and pushes the Ubuntu and Alpine environment images.
