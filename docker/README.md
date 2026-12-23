# cewe2pdf in Docker

Runs [cewe2pdf](https://github.com/bash0/cewe2pdf) in a container with no network
access, a read-only filesystem and your album mounted read-only. The only place
it can write is the output folder you give it.

This is separate from the repository's top-level `Dockerfile`, which builds
from your checkout, runs as root and mounts the album folder writable.

The image builds the exact commit that was reviewed
(`eaaf6c27de5dd28f6be09ac5eeec358cb73b4bbd`, 2 Dec 2026). The build is the only
step that needs the internet: it fetches the source from GitHub, Ubuntu packages
and pinned Python packages from PyPI.

## Build

From this folder:

```bash
docker build -t cewe2pdf .
```

To build a newer cewe2pdf version later, pass its commit (and review it first):

```bash
docker build --build-arg CEWE2PDF_COMMIT=<full-commit-sha> -t cewe2pdf .
```

## Convert an album

Mount the folder that contains the `.mcf`/`.mcfx` file at `/album`. For an
`.mcf` file, that folder also holds the `<name>_mcf-Dateien` image folder.
Mount an output folder at `/out` and always pass `--outFile /out/...`, because
the album folder is read-only.

### Linux / macOS

```bash
cd /path/to/album-folder
mkdir -p pdf
docker run --rm --network none --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges --user "$(id -u):$(id -g)" -v "$PWD":/album:ro -v "$PWD/pdf":/out cewe2pdf --outFile /out/MyAlbum.pdf MyAlbum.mcf
```

### Windows (PowerShell, Docker Desktop)

```powershell
cd C:\path\to\album-folder
mkdir pdf
docker run --rm --network none --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges -v "${PWD}:/album:ro" -v "${PWD}\pdf:/out" cewe2pdf --outFile /out/MyAlbum.pdf MyAlbum.mcf
```

Any other cewe2pdf option, such as `--keepDoublePages` or `--pages 1-12`, goes
after `cewe2pdf`. Run `docker run --rm cewe2pdf --help` to list them.

## Include CEWE backgrounds, clip-art and fonts (recommended)

Without the CEWE editor's resources, cewe2pdf still converts your photos and
text, but it substitutes standard fonts and leaves out CEWE backgrounds,
clip-art and passepartouts. To include them, mount two more folders read-only:

| Mount at | What                                   | Typical location on your machine |
|----------|----------------------------------------|----------------------------------|
| `/cewe`  | The CEWE editor's install folder (the one containing `Resources/`) | Windows: `C:\Program Files\<your CEWE edition>`; Linux: wherever you installed it |
| `/hps`   | CEWE's downloaded-content folder (contains a numbered folder such as `5026`) | Windows: `%LOCALAPPDATA%\CEWE\hps` (older: `%PROGRAMDATA%\hps`); Linux/macOS: `~/.mcf/hps` |

Then put a `cewe2pdf.ini` in the album folder containing:

```ini
[DEFAULT]
cewe_folder = /cewe
hpsFolder = /hps
```

Add both mounts to the `docker run` command before `cewe2pdf`. For example, on Windows:

```powershell
docker run --rm --network none --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges -v "${PWD}:/album:ro" -v "${PWD}\pdf:/out" -v "C:\Program Files\<your CEWE edition>:/cewe:ro" -v "${env:LOCALAPPDATA}\CEWE\hps:/hps:ro" cewe2pdf --outFile /out/MyAlbum.pdf MyAlbum.mcf
```

The log should then show `cewe_folder is /cewe` and
`key account folder set to /hps/<number>`.

Fonts that are installed only on your own computer, and not shipped with CEWE,
are not visible inside the container. See the `additional_fonts.txt` section of
the cewe2pdf README if an album uses such fonts. Any font files it lists must
also be mounted into the container.

## What the run flags do

| Flag | Effect |
|------|--------|
| `--network none` | No network access at all |
| `--read-only --tmpfs /tmp` | The container's own files can't be changed; scratch space is in memory and discarded |
| `--cap-drop ALL --security-opt no-new-privileges` | No elevated Linux privileges |
| `--user "$(id -u):$(id -g)"` (Linux) | Output files are owned by you, not by uid 1000 |
| `:ro` on mounts | Album and CEWE folders are read-only |
| `--rm` | The container is deleted after each run |
