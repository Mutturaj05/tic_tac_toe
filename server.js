const WebSocket = require("ws");

const server = new WebSocket.Server({ port: 8080 });

let clients = [];

server.on("connection", (ws) => {
  console.log("Player connected");
  clients.push(ws);

  ws.on("message", (msg) => {
    const data = JSON.parse(msg);

    // Broadcast the message to all other connected players
    clients.forEach((client) => {
      if (client !== ws && client.readyState === WebSocket.OPEN) {
        client.send(JSON.stringify(data));
      }
    });
  });

  ws.on("close", () => {
    console.log("Player disconnected");
    clients = clients.filter((client) => client !== ws);
  });
});

console.log("WebSocket Server running on ws://0.0.0.0:8080");
