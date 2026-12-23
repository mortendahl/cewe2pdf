# cewe2pdf in a locked-down container.
#
# Build:   docker build -t cewe2pdf .
# Run:     see README.md (use --network none and mount the album read-only)
#
# Ubuntu 24.04 ships Python 3.12, the version cewe2pdf is developed and tested on.

# ---- Stage 1: fetch the exact source revision that was reviewed ----
FROM ubuntu:24.04 AS source
ARG CEWE2PDF_COMMIT=eaaf6c27de5dd28f6be09ac5eeec358cb73b4bbd
RUN apt-get update \
 && apt-get install -y --no-install-recommends git ca-certificates \
 && rm -rf /var/lib/apt/lists/*
RUN git init /src \
 && git -C /src remote add origin https://github.com/bash0/cewe2pdf.git \
 && git -C /src fetch --depth 1 origin "$CEWE2PDF_COMMIT" \
 && git -C /src checkout --detach FETCH_HEAD \
 # Tests, docs and git metadata are not needed at runtime.
 && rm -rf /src/.git /src/tests /src/documents /src/.github

# ---- Stage 2: runtime image ----
FROM ubuntu:24.04

# libcairo2 is the one system library cewe2pdf needs (for cairosvg).
RUN apt-get update \
 && apt-get install -y --no-install-recommends python3 python3-venv libcairo2 \
 && rm -rf /var/lib/apt/lists/*

RUN python3 -m venv /opt/venv
ENV PATH=/opt/venv/bin:$PATH

COPY --from=source /src/requirements-pinned.txt /tmp/requirements-pinned.txt

# Install only the runtime dependencies, at the project's pinned versions.
# The headless OpenCV build replaces opencv-python so no GUI/OpenGL libraries are needed.
# pylint, pytest and flake8 are development tools and are left out.
RUN OPENCV_VERSION="$(sed -n 's/^opencv-python==//p' /tmp/requirements-pinned.txt)" \
 && pip install --no-cache-dir \
      -c /tmp/requirements-pinned.txt \
      cairosvg fonttools lxml pillow pillow-heif pikepdf pyyaml reportlab pymupdf \
      "opencv-python-headless==${OPENCV_VERSION}" \
 && rm /tmp/requirements-pinned.txt

COPY --from=source /src /opt/cewe2pdf

# Run as an unprivileged user (uid 1000, the "ubuntu" user in this image);
# the program code itself is read-only to it.  HOME points at /tmp so that
# cewe2pdf's small font cache is writable whatever --user you run it as.
USER ubuntu
ENV HOME=/tmp
WORKDIR /album

ENTRYPOINT ["python", "/opt/cewe2pdf/cewe2pdf.py"]
CMD ["--help"]
