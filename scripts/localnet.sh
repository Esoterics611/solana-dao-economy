#!/usr/bin/env bash
set -euo pipefail

command -v solana >/dev/null || { echo "solana CLI not found"; exit 1; }

# Pick an RPC port (prefer 8899, fall back to 8890 if busy)
RPC_PORT=8899
if ss -lptn "( sport = :$RPC_PORT )" >/dev/null 2>&1; then
  RPC_PORT=8890
fi

# Clean old validator
pkill -f solana-test-validator || true
sleep 1

# Start validator
solana-test-validator --reset --quiet --rpc-port "$RPC_PORT" &
SPID=$!

# Wait for RPC health
ANCHOR_PROVIDER_URL="http://127.0.0.1:$RPC_PORT"
for i in {1..30}; do
  if curl -sS "$ANCHOR_PROVIDER_URL" \
    -H 'Content-Type: application/json' \
    -d '{"jsonrpc":"2.0","id":1,"method":"getHealth"}' | grep -q '"ok"'; then
    break
  fi
  echo "Waiting for RPC $ANCHOR_PROVIDER_URL ($i/30)..."
  sleep 1
done

# Configure clients to use this validator
export ANCHOR_PROVIDER_URL
solana config set --url "$ANCHOR_PROVIDER_URL" >/dev/null

# Fund wallet (ignore failure if faucet not ready yet)
solana airdrop 10 >/dev/null 2>&1 || true

echo "Building..."
anchor build

echo "Deploying..."
anchor deploy

echo "Running tests..."
anchor test --skip-local-validator

# Teardown
kill $SPID
wait $SPID 2>/dev/null || true
