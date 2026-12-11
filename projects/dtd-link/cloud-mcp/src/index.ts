export interface Env {
  LINK_HUB: DurableObjectNamespace;
  MCP_BEARER_TOKEN: string;
}

type JsonRpcRequest = {
  jsonrpc: "2.0";
  id?: string | number | null;
  method: string;
  params?: Record<string, unknown>;
};

type DeviceRecord = {
  deviceId: string;
  name: string;
  platform: "android" | "macos";
  online: boolean;
  lastSeenAt: string;
};

const SERVER_INFO = {
  name: "dtd-link",
  title: "DTD LINK",
  version: "0.1.0",
};

const TOOLS = [
  {
    name: "get_link_status",
    description: "Get the current DTD LINK cloud bridge status. Does not access files or change device settings.",
    inputSchema: { type: "object", properties: {}, additionalProperties: false },
    annotations: { readOnlyHint: true, destructiveHint: false, openWorldHint: false },
  },
  {
    name: "list_connected_devices",
    description: "List devices explicitly paired with DTD LINK and their last-seen status. Does not read device files or notifications.",
    inputSchema: { type: "object", properties: {}, additionalProperties: false },
    annotations: { readOnlyHint: true, destructiveHint: false, openWorldHint: false },
  },
  {
    name: "request_device_status",
    description: "Queue a read-only status request for one paired device. The device must be online and explicitly paired. This does not send files or change device settings.",
    inputSchema: {
      type: "object",
      properties: {
        deviceId: { type: "string", minLength: 1, maxLength: 128 },
        userConfirmed: { type: "boolean", const: true, description: "Must be true to confirm the user requested this status check." },
      },
      required: ["deviceId", "userConfirmed"],
      additionalProperties: false,
    },
    annotations: { readOnlyHint: true, destructiveHint: false, openWorldHint: false },
  },
];

function json(data: unknown, status = 200, headers: HeadersInit = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store", ...headers },
  });
}

function rpc(id: JsonRpcRequest["id"], result: unknown) {
  return json({ jsonrpc: "2.0", id: id ?? null, result });
}

function rpcError(id: JsonRpcRequest["id"], code: number, message: string) {
  return json({ jsonrpc: "2.0", id: id ?? null, error: { code, message } }, 200);
}

function isAuthorized(request: Request, env: Env) {
  const header = request.headers.get("authorization") ?? "";
  return Boolean(env.MCP_BEARER_TOKEN) && header === `Bearer ${env.MCP_BEARER_TOKEN}`;
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "GET" && url.pathname === "/health") {
      return json({ ok: true, service: "DTD LINK MCP", version: SERVER_INFO.version });
    }

    if (url.pathname !== "/mcp" || request.method !== "POST") {
      return json({ error: "Not found" }, 404);
    }

    if (!isAuthorized(request, env)) {
      return json({ error: "Unauthorized" }, 401, { "www-authenticate": 'Bearer realm="DTD LINK MCP"' });
    }

    let message: JsonRpcRequest;
    try {
      message = await request.json() as JsonRpcRequest;
    } catch {
      return json({ error: "Invalid JSON" }, 400);
    }

    if (message.jsonrpc !== "2.0" || typeof message.method !== "string") {
      return rpcError(message?.id, -32600, "Invalid JSON-RPC request");
    }

    if (message.method === "initialize") {
      return rpc(message.id, {
        protocolVersion: "2025-03-26",
        capabilities: { tools: { listChanged: false } },
        serverInfo: SERVER_INFO,
        instructions: "DTD LINK connects user-owned Android and macOS devices. Only expose paired-device status initially. Do not claim file transfer, clipboard, notification, or remote-control capabilities until those features are implemented and explicitly enabled in the device apps.",
      });
    }

    if (message.method === "notifications/initialized" || message.method === "notifications/cancelled") {
      return new Response(null, { status: 202 });
    }

    if (message.method === "ping") {
      return rpc(message.id, {});
    }

    if (message.method === "tools/list") {
      return rpc(message.id, { tools: TOOLS });
    }

    if (message.method === "tools/call") {
      const params = (message.params ?? {}) as { name?: string; arguments?: Record<string, unknown> };
      const args = params.arguments ?? {};
      const hub = env.LINK_HUB.get(env.LINK_HUB.idFromName("primary"));

      try {
        if (params.name === "get_link_status") {
          const response = await hub.fetch("https://hub.internal/status");
          const status = await response.json();
          return rpc(message.id, { content: [{ type: "text", text: JSON.stringify(status) }], structuredContent: status });
        }

        if (params.name === "list_connected_devices") {
          const response = await hub.fetch("https://hub.internal/devices");
          const data = await response.json();
          return rpc(message.id, { content: [{ type: "text", text: JSON.stringify(data) }], structuredContent: data });
        }

        if (params.name === "request_device_status") {
          if (args.userConfirmed !== true || typeof args.deviceId !== "string" || !args.deviceId.trim()) {
            return rpc(message.id, { isError: true, content: [{ type: "text", text: "A device ID and explicit user confirmation are required." }] });
          }
          const response = await hub.fetch("https://hub.internal/commands", {
            method: "POST",
            headers: { "content-type": "application/json" },
            body: JSON.stringify({ deviceId: args.deviceId, command: "get_status", requestedAt: new Date().toISOString() }),
          });
          const result = await response.json() as Record<string, unknown>;
          return rpc(message.id, {
            isError: !response.ok,
            content: [{ type: "text", text: JSON.stringify(result) }],
            structuredContent: result,
          });
        }

        return rpcError(message.id, -32602, "Unknown tool");
      } catch {
        return rpc(message.id, { isError: true, content: [{ type: "text", text: "DTD LINK cloud bridge is temporarily unavailable." }] });
      }
    }

    return rpcError(message.id, -32601, "Method not found");
  },
};

export class LinkHub {
  private state: DurableObjectState;

  constructor(state: DurableObjectState) {
    this.state = state;
  }

  async fetch(request: Request): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "GET" && url.pathname === "/status") {
      const devices = await this.state.storage.list<DeviceRecord>({ prefix: "device:" });
      return json({
        service: "DTD LINK",
        cloudBridge: "ready",
        pairedDevices: devices.size,
        onlineDevices: [...devices.values()].filter((device) => device.online).length,
        capabilities: { fileTransfer: false, clipboardSync: false, notificationRelay: false, remoteControl: false },
        note: "Device-agent pairing and relay transport are not implemented yet.",
      });
    }

    if (request.method === "GET" && url.pathname === "/devices") {
      const devices = await this.state.storage.list<DeviceRecord>({ prefix: "device:" });
      return json({ devices: [...devices.values()] });
    }

    if (request.method === "POST" && url.pathname === "/commands") {
      const input = await request.json() as { deviceId?: string; command?: string; requestedAt?: string };
      if (!input.deviceId || input.command !== "get_status") {
        return json({ error: "Only get_status is supported in this milestone." }, 400);
      }
      const device = await this.state.storage.get<DeviceRecord>(`device:${input.deviceId}`);
      if (!device) return json({ error: "Device is not paired with this DTD LINK account." }, 404);
      if (!device.online) return json({ error: "Device is offline." }, 409);
      const commandId = crypto.randomUUID();
      await this.state.storage.put(`command:${commandId}`, {
        commandId,
        deviceId: input.deviceId,
        command: "get_status",
        requestedAt: input.requestedAt ?? new Date().toISOString(),
        state: "queued",
      });
      return json({ accepted: true, commandId, state: "queued", message: "Status request queued. Device polling is a later milestone." }, 202);
    }

    return json({ error: "Not found" }, 404);
  }
}
