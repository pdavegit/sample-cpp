# sample-cpp

C++ JSON pretty-printer that uses Boost, RapidJSON, and log4cxx.

The same formatter is available in two ways:

- An HTTP service that accepts raw JSON in a POST body and returns pretty-printed JSON.
- A command-line program that reads gzip-compressed JSON and writes pretty-printed JSON.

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

`docker run` stays in the foreground. In another terminal, POST JSON to `/json`:

```sh
curl -sS http://127.0.0.1:8001/json --data '{"program":"main","purpose":"docker test"}'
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
gzip -dc input.json.gz | curl -sS http://127.0.0.1:8001/json --data @-
```

## Command-line program

The CLI reads a gzip file, not plain JSON.

Native build dependencies include g++, Boost iostreams and program_options, log4cxx, RapidJSON headers, and zlib. Then:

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

- Boost.Test cases for `JsonPrinter` and logger setup
- CLI tests for help, required options, gzip pretty-print, invalid JSON, gzip and option errors, a missing logger config, and an unwritable output path
- FastCGI handler tests that start a private daemon and POST valid and invalid JSON

Unit and CLI tests need g++, Boost.Test, Boost iostreams and program_options, log4cxx, RapidJSON headers, and zlib.

Handler tests also need nginx, curl, sudo, and a FastCGI daemon install at `/usr/app`. If `fastcgi-daemon2`, nginx, or curl is missing, the handler target prints a skip message and the rest of the suite still runs.

## Other images

Alpine CLI images and the Jenkins image are built from the Dockerfiles in `src/`. `src/Makefile.docker` builds and pushes the Ubuntu and Alpine environment images.
