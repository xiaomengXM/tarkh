// Politique d'exposition du moteur llama-server.
// Boucle locale : pas de clé. Toute autre adresse : clé obligatoire.
// La clé n'est jamais écrite dans la page ; elle vient de l'environnement ou du champ.

const LOOPBACK = new Set(["127.0.0.1", "localhost", "::1", "[::1]"]);

export function isLoopback(host) {
  return LOOPBACK.has(String(host || "").trim().toLowerCase());
}

export function exposurePolicy({ host, port, apiKey }) {
  const raw = String(host || "").trim().toLowerCase();
  const loopback = isLoopback(raw);
  const key = String(apiKey || "").trim();
  const keyRequired = !loopback;
  const allowed = loopback || key.length > 0;
  const shownHost = raw === "::1" ? "[::1]" : raw;
  const openaiBaseUrl = `http://${shownHost}:${port}/v1`;
  return {
    loopback,
    keyRequired,
    allowed,
    openaiBaseUrl,
    bindHost: allowed ? (loopback ? "127.0.0.1" : "0.0.0.0") : null,
    error: allowed ? null : "连接非本机回环地址时必须提供 API 密钥。",
  };
}

export function uiExposureLines(policy) {
  return {
    base: policy.openaiBaseUrl,
    key: policy.keyRequired ? "是" : "否",
  };
}

export function authHeaders(apiKey) {
  const key = String(apiKey || "").trim();
  if (!key) return {};
  return { Authorization: `Bearer ${key}` };
}
