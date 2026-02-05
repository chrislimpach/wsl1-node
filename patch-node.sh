#!/bin/sh
# APT hook handler for patching Node.js on WSL1

INSTALL_DIR=$(readlink -f "$0")
INSTALL_DIR=$(dirname "$INSTALL_DIR")

TARGET_PKG="nodejs"
FLAG_FILE="/var/lib/misc/patch_pending_$TARGET_PKG"
PATCHER_SCRIPT="${INSTALL_DIR}/patch-node.py"

case "$1" in
    --check)
        # APT sends the list of .debs to stdin (format: file size md5sum)
        # We're looking for lines containing our target package
        if grep -q "/${TARGET_PKG}_" ; then
            touch "$FLAG_FILE"
        fi
        ;;
    --apply)
        if [ -f "$FLAG_FILE" ]; then
            echo "Detected update for $TARGET_PKG. Applying WSL1 patch..."
            
            # Get the node binary path (after it's been installed)
            NODE_BINARY=$(which node 2>/dev/null || echo "/usr/bin/node")
            NODE_DIVERTED="${NODE_BINARY}.distrib"
            
            # Ensure the divert exists and points to the correct location
            CURRENT_DIVERT=$(dpkg-divert --list "$NODE_BINARY")
            if [ -z "$CURRENT_DIVERT" ]; then
                echo "Creating diversion for $NODE_BINARY..."
                dpkg-divert --add --rename --divert "$NODE_DIVERTED" "$NODE_BINARY"
            elif ! echo "$CURRENT_DIVERT" | grep -q "to $NODE_DIVERTED" ; then
                echo "WARNING: Diversion exists but points to wrong location:"
                echo "$CURRENT_DIVERT"
                echo "Expected: to $NODE_DIVERTED"
                echo "Skipping patch to avoid conflicts." >&2
                rm "$FLAG_FILE"
                exit 0
            fi

            # Run the patcher
            if [ -f "$PATCHER_SCRIPT" ]; then
                if python3 "$PATCHER_SCRIPT" "$NODE_DIVERTED" "$NODE_BINARY" ; then
                    # Copy permissions from the original
                    chmod --reference="$NODE_DIVERTED" "$NODE_BINARY"
                    echo "Node.js binary patched successfully for WSL1."
                else
                    echo "ERROR: Failed to patch Node.js binary!" >&2
                fi
            else
                echo "ERROR: Patcher script not found at $PATCHER_SCRIPT" >&2
            fi

            rm "$FLAG_FILE"
        fi
        ;;
    *)
        echo "Usage: $0 {--check|--apply}" >&2
        exit 1
        ;;
esac
