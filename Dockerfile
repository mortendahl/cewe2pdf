FROM python:3.12-slim

# libcairo2 is the one system library the Python dependencies need
# (cairosvg, via cairocffi). OpenCV is installed as its headless build
# below, so no OpenGL/GUI libraries are required.
RUN apt-get update && apt-get install -y --no-install-recommends \
    libcairo2 \
    && rm -rf /var/lib/apt/lists/*

# Install the runtime dependencies at the versions pinned in
# requirements-pinned.txt. Development tools (mypy, pylint, pytest, flake8)
# are left out, and opencv-python is swapped for opencv-python-headless at
# the same pinned version.
COPY requirements.txt requirements-pinned.txt /tmp/
RUN OPENCV_VERSION="$(sed -n 's/^opencv-python==//p' /tmp/requirements-pinned.txt)" \
    && grep -vE '^\s*(mypy|pylint|pytest|flake8)\b' /tmp/requirements.txt \
       | sed -E "s/^opencv-python\b.*/opencv-python-headless==${OPENCV_VERSION}/" \
       > /tmp/requirements-runtime.txt \
    && pip install --no-cache-dir --root-user-action=ignore \
       -c /tmp/requirements-pinned.txt -r /tmp/requirements-runtime.txt \
    && rm /tmp/requirements*.txt

WORKDIR /app
COPY . .

# Run as an unprivileged user; the program files stay owned by root, so the
# program cannot modify itself. HOME points at /tmp so cewe2pdf's small font
# cache is writable whatever --user the container is run as.
RUN useradd --uid 1000 --no-create-home cewe
USER cewe
ENV HOME=/tmp

# cewe2pdf.ini and loggerconfig.yaml are looked up in the current
# directory, so keep /app as the workdir.
# Mount your album folder at /data (see README.md, "Run with Docker").
ENTRYPOINT ["python", "cewe2pdf.py"]
CMD ["--help"]
