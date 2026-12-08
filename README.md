# ModelMorphosis Studio

## Install and update

On macOS, open the DMG, drag ModelMorphosis into Applications and launch it. The app is ad-hoc signed. On Windows x64, run the MSI and open ModelMorphosis from Start. On desktop Linux, extract the tarball and run its install.sh as your regular user. All three launchers require a working Docker engine with Compose. Projects and the training cache use named Docker volumes under the stable Compose project name modelmorphosis.

In installed Studio, click the refresh icon beside Version. When a newer stable release is available, choose Prepare update and allow the browser to open the ModelMorphosis launcher. It pulls the versioned images while Studio is running and asks before restarting. Choosing Later keeps the current version running. A failed Compose health check triggers an attempt to restore the previous runtime. The updater uses the installed Compose configuration; a future change to the deployment topology requires a compatible configuration update. Release candidates are available for fresh installs; update checks follow public stable releases.

### Connect Ollama

Install and start Ollama on the host and pull a preparation model before analyzing assets. Containers contact Ollama at `http://host.docker.internal:11434`. On Linux, configure Ollama to listen on an address reachable from the Docker bridge and restrict access to trusted clients. For a different address, add `MM_OLLAMA_URL=http://YOUR-OLLAMA-HOST:11434` to `.env`.

This release includes CPU LoRA training for SmolLM2 135M. GPU configurations in the compatibility matrix are candidates. All five runtime images use the version in `.env`. Use the installed launcher to start Studio again.
