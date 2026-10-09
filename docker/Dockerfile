FROM debian:12-slim@sha256:88200866dfff7ea7f5cbcb6ec7c8a701889efe6fe859fe64d6990e4b07ea4171 AS builder

ENV DEBIAN_FRONTEND=noninteractive
ARG REGENIE_VERSION=4.1.3.1
ARG REGENIE_TAG=v4.1.3.1
ARG REGENIE_COMMIT=65ec67f7382bb8c869ced0e7f1ca0857e7484225
ARG REGENIE_SHA256=8dacc5b854f73544de0f53219397be92ae85cc5649dd80b1573df9357c3b8bf5
ARG BUILD_JOBS=2
ARG BGEN_VERSION=1.1.7
ARG BGEN_SHA256=6476b077af6c8e98e85fd7e09f58cb3fdf143ff91850c984248fd4dc2d74a8c3
ARG HTSLIB_VERSION=1.18
ARG HTSLIB_SHA256=f1ab53a593a2320a1bfadf4ef915dae784006c5b5c922c8a8174d7530a9af18f

RUN set -eux; \
    for attempt in 1 2 3; do \
      if apt-get -o Acquire::Retries=5 update \
        && apt-get -o Acquire::Retries=5 install -y --no-install-recommends \
          build-essential \
          bzip2 \
          ca-certificates \
          cmake \
          curl \
          gfortran \
          libboost-iostreams-dev \
          libbz2-dev \
          libcurl4-openssl-dev \
          liblapack-dev \
          liblapacke-dev \
          liblzma-dev \
          libopenblas-dev \
          libssl-dev \
          python3 \
          zlib1g-dev; then \
        break; \
      fi; \
      if [ "${attempt}" = 3 ]; then exit 1; fi; \
      rm -rf /var/lib/apt/lists/*; \
      sleep "$((attempt * 5))"; \
    done; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /tmp/regenie-build

RUN set -eux; \
    curl -fL --retry 5 --retry-delay 5 --retry-all-errors \
      -o regenie.tar.gz \
      "https://github.com/rgcgithub/regenie/archive/refs/tags/${REGENIE_TAG}.tar.gz"; \
    echo "${REGENIE_SHA256}  regenie.tar.gz" | sha256sum -c -; \
    mkdir regenie-src; \
    tar -xzf regenie.tar.gz -C regenie-src --strip-components=1; \
    test "$(cat regenie-src/VERSION)" = "${REGENIE_VERSION}"

RUN set -eux; \
    curl -fL --retry 5 --retry-delay 5 --retry-all-errors \
      -o bgen.tar.gz \
      "https://enkre.net/cgi-bin/code/bgen/tarball/release/v${BGEN_VERSION}"; \
    echo "${BGEN_SHA256}  bgen.tar.gz" | sha256sum -c -; \
    mkdir bgen-src; \
    tar -xzf bgen.tar.gz -C bgen-src --strip-components=1; \
    cd bgen-src; \
    grep -F 'std::ios::streampos origin' src/View.cpp >/dev/null; \
    sed -i 's/std::ios::streampos origin/std::streampos origin/' src/View.cpp; \
    python3 waf configure; \
    python3 waf -j"${BUILD_JOBS}"; \
    test -s build/libbgen.a

RUN set -eux; \
    curl -fL --retry 5 --retry-delay 5 --retry-all-errors \
      -o htslib.tar.bz2 \
      "https://github.com/samtools/htslib/releases/download/${HTSLIB_VERSION}/htslib-${HTSLIB_VERSION}.tar.bz2"; \
    echo "${HTSLIB_SHA256}  htslib.tar.bz2" | sha256sum -c -; \
    mkdir htslib-src; \
    tar -xjf htslib.tar.bz2 -C htslib-src --strip-components=1; \
    cd htslib-src; \
    ./configure --prefix=/usr/local --disable-plugins; \
    make -j"${BUILD_JOBS}"; \
    make install; \
    test -s /usr/local/lib/libhts.a

ARG BUILDARCH
ARG TARGETARCH

RUN set -eux; \
    cd regenie-src; \
    build_jobs=1; \
    if [ -n "${BUILDARCH}" ] && [ "${BUILDARCH}" = "${TARGETARCH}" ]; then \
      build_jobs="${BUILD_JOBS}"; \
    fi; \
    BGEN_PATH=/tmp/regenie-build/bgen-src \
    HAS_BOOST_IOSTREAM=1 \
    HTSLIB_PATH=/usr/local/lib \
    OPENBLAS_ROOT=/usr \
    STATIC=0 \
      cmake -S . -B build \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/opt/regenie; \
    cmake --build build --parallel "${build_jobs}"; \
    cmake --install build; \
    strip /opt/regenie/bin/regenie; \
    mkdir -p \
      /opt/regenie/share/doc/regenie \
      /opt/regenie/share/licenses/regenie \
      /opt/regenie/share/regenie/scripts; \
    cp README.md RELEASE_LOG.md VERSION /opt/regenie/share/doc/regenie/; \
    cp ../regenie.tar.gz /opt/regenie/share/licenses/regenie/regenie-source.tar.gz; \
    cp LICENSE /opt/regenie/share/licenses/regenie/REGENIE-LICENSE; \
    cp external_libs/LBFGSpp/LICENSE.md /opt/regenie/share/licenses/regenie/LBFGSpp-LICENSE; \
    cp external_libs/cxxopts/LICENSE /opt/regenie/share/licenses/regenie/cxxopts-LICENSE; \
    cp external_libs/pgenlib/LICENSE /opt/regenie/share/licenses/regenie/pgenlib-LICENSE; \
    cp -a example /opt/regenie/share/regenie/example; \
    cp scripts/parseLD.r /opt/regenie/share/regenie/scripts/parseLD.r; \
    cp /tmp/regenie-build/bgen-src/LICENSE_1_0.txt \
      /opt/regenie/share/licenses/regenie/BGEN-LICENSE; \
    cp /tmp/regenie-build/bgen-src/3rd_party/zstd-1.1.0/LICENSE \
      /opt/regenie/share/licenses/regenie/BGEN-zstd-LICENSE; \
    cp /tmp/regenie-build/htslib-src/LICENSE \
      /opt/regenie/share/licenses/regenie/HTSlib-LICENSE; \
    cp /tmp/regenie-build/htslib-src/htscodecs/LICENSE.md \
      /opt/regenie/share/licenses/regenie/HTSlib-htscodecs-LICENSE; \
    binary_sha="$(sha256sum /opt/regenie/bin/regenie | awk '{print $1}')"; \
    printf '%s\n' \
      "upstream_repo=https://github.com/rgcgithub/regenie" \
      "upstream_tag=${REGENIE_TAG}" \
      "upstream_commit=${REGENIE_COMMIT}" \
      "source_url=https://github.com/rgcgithub/regenie/archive/refs/tags/${REGENIE_TAG}.tar.gz" \
      "source_sha256=${REGENIE_SHA256}" \
      "runtime_version=${REGENIE_VERSION}.gz" \
      "bgen_version=${BGEN_VERSION}" \
      "bgen_sha256=${BGEN_SHA256}" \
      "bgen_compat_patch=src/View.cpp:std::ios::streampos-to-std::streampos" \
      "htslib_version=${HTSLIB_VERSION}" \
      "htslib_sha256=${HTSLIB_SHA256}" \
      "build_features=OpenBLAS,Boost_IOStreams,HTSlib,OpenMP" \
      "runtime_binary_sha256=${binary_sha}" \
      > /opt/regenie/share/doc/regenie/source.txt

FROM debian:12-slim@sha256:88200866dfff7ea7f5cbcb6ec7c8a701889efe6fe859fe64d6990e4b07ea4171

ENV DEBIAN_FRONTEND=noninteractive

RUN set -eux; \
    for attempt in 1 2 3; do \
      if apt-get -o Acquire::Retries=5 update \
        && apt-get -o Acquire::Retries=5 install -y --no-install-recommends \
          ca-certificates \
          gzip \
          libboost-iostreams1.74.0 \
          libbz2-1.0 \
          libcurl4 \
          libgfortran5 \
          libgomp1 \
          liblapack3 \
          liblapacke \
          liblzma5 \
          libopenblas0-pthread \
          libssl3 \
          zlib1g; then \
        break; \
      fi; \
      if [ "${attempt}" = 3 ]; then exit 1; fi; \
      rm -rf /var/lib/apt/lists/*; \
      sleep "$((attempt * 5))"; \
    done; \
    mkdir -p /opt/regenie/share/provenance; \
    dpkg-query -W -f='${Package}\t${Version}\t${Installed-Size}\n' \
      > /opt/regenie/share/provenance/debian-packages.tsv; \
    rm -rf /usr/share/man/* /usr/share/locale/*; \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*

COPY --from=builder /opt/regenie /opt/regenie
COPY docker/regenie-smoke.sh /usr/local/bin/regenie-smoke

RUN set -eux; \
    chmod 0755 /usr/local/bin/regenie-smoke; \
    ln -s /opt/regenie/bin/regenie /usr/local/bin/regenie; \
    regenie-smoke buildtime

ENV TAFFISH_ENV=TAFFISH
ENV TAFFISH_NAME=regenie
ENV PATH=/opt/regenie/bin:${PATH}

WORKDIR /work
