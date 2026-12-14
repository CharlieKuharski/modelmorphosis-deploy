# ModelMorphosis Studio

## Install and update

On macOS, open the DMG, drag ModelMorphosis into Applications and launch it. The app is ad-hoc signed. On Windows x64, run the MSI and open ModelMorphosis from Start. On desktop Linux, extract the tarball and run its install.sh as your regular user. All three launchers require a working Docker engine with Compose. Projects and the training cache use named Docker volumes under the stable Compose project name modelmorphosis.

Select Latest in Studio and choose Restart to update. Studio stops while images download and reconnects after verification. If startup fails, the manager attempts to restore the previous images. The updater requires Docker socket access. Only run trusted deployment files.

### Connect Ollama

Install and start Ollama on the host and pull a preparation model before analyzing assets. Containers contact Ollama at `http://host.docker.internal:11434`. On Linux, configure Ollama to listen on an address reachable from the Docker bridge and restrict access to trusted clients. For a different address, add `MM_OLLAMA_URL=http://YOUR-OLLAMA-HOST:11434` to `.env`.

This release includes CPU LoRA training for SmolLM2 135M. GPU configurations in the compatibility matrix are candidates. All six runtime images use the version in `.env`. Use the installed launcher to start Studio again.
