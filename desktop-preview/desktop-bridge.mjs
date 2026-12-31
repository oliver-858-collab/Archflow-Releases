/* Desktop-only local stdin/stdout bridge. No node/npm/Codex/development directory required. */
import { createBridge, mcpMessage } from './web/archflow-ai-bridge.mjs';
import { createInterface } from 'node:readline';

const args = process.argv.slice(2);
let port = 47941;
if (args.length) {
  if (args.length !== 2 || args[0] !== '--port') throw Error('Usage: archflow-mcp [--port PORT]');
  port = Number(args[1]);
}
const bridge = createBridge({ port, origins: ['http://127.0.0.1:5198'] });
await bridge.start();
const rl = createInterface({ input: process.stdin, crlfDelay: Infinity });
rl.on('line', line => {
  if (!line.trim()) return;
  let message;
  try {
    if (line.length > 100000) throw Error('Message too large');
    message = JSON.parse(line);
  } catch {
    process.stdout.write(JSON.stringify({ jsonrpc: '2.0', id: null, error: { code: -32700, message: 'Parse error' } }) + '\n');
    return;
  }
  void mcpMessage(bridge, message).then(response => {
    if (response) process.stdout.write(JSON.stringify(response) + '\n');
  }).catch(err => {
    console.error('Archflow local bridge:', err.message);
  });
});
let closing = false;
function stop() {
  if (closing) return;
  closing = true;
  rl.close();
  void bridge.stop();
}
rl.on('close', stop);
for (const signal of ['SIGTERM','SIGINT']) process.once(signal, stop);
