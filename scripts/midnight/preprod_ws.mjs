// A bounded, public protocol probe. No wallet keys or viewing keys enter it.
let finished = false;
let socket;
const finish = state => {
  if (finished) return;
  finished = true;
  clearTimeout(timer);
  console.log(JSON.stringify({ state, protocol: 'graphql-transport-ws' }));
  socket?.close();
};
const timer = setTimeout(() => finish('timeout'), 5000);
try {
  socket = new WebSocket('ws://127.0.0.1:28088/api/v4/graphql/ws', 'graphql-transport-ws');
  socket.addEventListener('open', () => socket.send(JSON.stringify({ type: 'connection_init' })));
  socket.addEventListener('message', event => {
    try {
      const frame = JSON.parse(String(event.data));
      if (frame.type === 'connection_ack') finish('acknowledged');
      else if (frame.type === 'ping') socket.send(JSON.stringify({ type: 'pong' }));
      else if (frame.type === 'error') finish('protocol-error');
    } catch { finish('invalid-frame'); }
  });
  socket.addEventListener('error', () => finish('connection-error'));
  socket.addEventListener('close', () => finish('closed-before-ack'));
} catch { finish('unsupported-client'); }
