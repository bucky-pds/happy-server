#!/bin/bash
set -e

# Update happy-server from upstream and redeploy
# Usage: ./update.sh

echo "==> Fetching upstream (slopus/happy-server)..."
git fetch upstream

echo "==> Rebasing self-hosted branch onto upstream/main..."
git rebase upstream/main

echo "==> Rebuilding container image..."
podman build -t happy-server:latest .

echo "==> Restarting stack..."
podman compose down
podman compose up -d

echo "==> Waiting for server to start..."
sleep 15

# Check if happy-server is running (not crash-looping)
STATUS=$(podman inspect --format='{{.State.Status}}' happy-server-happy-server-1 2>/dev/null || echo "unknown")
UPTIME=$(podman inspect --format='{{.State.StartedAt}}' happy-server-happy-server-1 2>/dev/null || echo "unknown")

if [ "$STATUS" = "running" ]; then
    echo "==> Server is running (started at $UPTIME)"
    echo "==> Testing endpoint..."
    curl -sk https://bms4.lan:3030/ && echo ""
    echo "==> Update complete!"
else
    echo "!!! Server status: $STATUS — check logs:"
    echo "    podman logs happy-server-happy-server-1 | tail -30"
    exit 1
fi
