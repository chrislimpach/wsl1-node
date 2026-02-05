# WSL1 Node.js Patcher

Automatically patches Node.js binaries on WSL1 to fix page size compatibility issues.

## Problem

Node.js binaries on modern Debian distributions are compiled with a 64KB page size, which is incompatible with WSL1 (which uses 4KB pages). This causes Node.js to fail to start on WSL1 with the error:

```
-bash: /usr/bin/node: cannot execute binary file: Exec format error
```

## Solution

This package provides an APT hook that automatically patches the Node.js binary after package updates, adjusting the page size to be compatible with WSL1.

## Installation

```bash
sudo make install
```

If Node.js is already installed, you'll need to reinstall it to apply the patch:

```bash
sudo apt reinstall nodejs
```

This will install:
- `/usr/local/libexec/wsl1-node/patch-node.sh` - APT hook handler
- `/usr/local/libexec/wsl1-node/patch-node.py` - Binary patcher script
- `/etc/apt/apt.conf.d/99-patch-wsl1-node` - APT configuration

## Uninstallation

```bash
sudo make uninstall
```

This will remove all installed files and restore the original Node.js binary if diverted.

## How It Works

1. **Pre-Install Hook**: Before APT installs packages, the hook checks if Node.js is being updated
2. **Post-Install Hook**: After installation completes, the hook applies the patch if Node.js was updated
3. **Binary Diversion**: Uses `dpkg-divert` to preserve the original binary while providing a patched version

## Requirements

- WSL1 environment
- Python 3
- `envsubst` command (from gettext-base package)
- Node.js package installed via APT

## License

MIT License

Copyright (c) 2026 Christian Limpach <Christian.Limpach@gmail.com>

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## Author

Christian Limpach <Christian.Limpach@gmail.com>
