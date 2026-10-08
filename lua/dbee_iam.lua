-- nvim-dbee source for AWS RDS/Aurora Postgres with IAM authentication.
--
-- dbee bakes the URL (and therefore the token) into the connection when it is
-- created. IAM tokens are valid for 15 minutes for *new* connections, so this
-- source re-mints tokens every time it is (re)loaded. Use :DbeeIamRefresh, or
-- just toggle dbee: a stale source is reloaded automatically on open.
local M = {}

local SOURCE_NAME = "aws-iam"
local TOKEN_TTL = 14 * 60 -- seconds; IAM tokens are valid for 15 minutes

-- ── config ──────────────────────────────────────────────────────────────────
-- Per connection:
--   name        display name in the dbee drawer (required)
--   cluster     db-cluster-identifier (required unless `host` is given)
--   host        explicit hostname (skips endpoint lookup; e.g. for instances)
--   username    db user with rds_iam granted (required)
--   dbname      database name (required)
--   read_write  true => writer endpoint, else reader (default reader)
--   region      AWS region (optional; falls back to profile/env default)
--   profile     AWS profile (optional; falls back to $AWS_PROFILE)
--   port        default 5432
--   ssl_ca_path RDS CA bundle; enables sslmode=verify-full if readable
M.connections = {
  {
    name = "prod read",
    cluster = "cluster",
    username = "jaan@indo.is",
    dbname = "indo",
    read_write = false,
    region = "eu-west-1",
    profile = "indo-prod-ops",
    ssl_ca_path = "~/.aws/rds-global-bundle.pem",
  },
  {
    name = "dev write",
    cluster = "cluster",
    profile = "indo-dev-admin",
    username = "admin",
    dbname = "indo",
    read_write = true,
    region = "eu-west-1",
    ssl_ca_path = "~/.aws/rds-global-bundle.pem",
  },
}

-- ── helpers ─────────────────────────────────────────────────────────────────
---@param args string[]
---@return string
local function aws(args, spec)
  local cmd = { "aws" }
  vim.list_extend(cmd, args)
  if spec.region then
    vim.list_extend(cmd, { "--region", spec.region })
  end
  if spec.profile then
    vim.list_extend(cmd, { "--profile", spec.profile })
  end
  local res = vim.system(cmd, { text = true }):wait()
  if res.code ~= 0 then
    error(string.format("`%s` failed (exit %d): %s", table.concat(cmd, " "), res.code, vim.trim(res.stderr or "")))
  end
  return vim.trim(res.stdout or "")
end

-- Strict percent-encoding (everything but RFC 3986 unreserved chars).
-- vim.uri_encode leaves / : @ & = alone, which breaks the URL userinfo.
local function pct_encode(s)
  return (s:gsub("[^A-Za-z0-9%-%._~]", function(c)
    return string.format("%%%02X", c:byte())
  end))
end

-- Cluster endpoints basically never change; avoid an API call per refresh.
local host_cache = {}

local function resolve_host(spec)
  if spec.host then
    return spec.host
  end
  local kind = spec.read_write and "writer" or "reader"
  local key = table.concat({ spec.profile or os.getenv("AWS_PROFILE") or "", spec.region or "", spec.cluster, kind }, "|")
  if host_cache[key] then
    return host_cache[key]
  end
  local host = aws({
    "rds",
    "describe-db-cluster-endpoints",
    "--db-cluster-identifier",
    spec.cluster,
    "--filters",
    "Name=db-cluster-endpoint-type,Values=" .. kind,
    "--query",
    "DBClusterEndpoints[0].Endpoint",
    "--output",
    "text",
  }, spec)
  if host == "" or host == "None" then
    error(string.format("no %s endpoint found for cluster '%s'", kind, spec.cluster))
  end
  host_cache[key] = host
  return host
end

---@return ConnectionParams
local function build_conn(spec, idx)
  assert(spec.name, "name is required")
  assert(spec.cluster or spec.host, "cluster or host is required")
  assert(spec.username, "username is required")
  assert(spec.dbname, "dbname is required")

  local port = spec.port or 5432
  local host = resolve_host(spec)
  local token = aws({
    "rds",
    "generate-db-auth-token",
    "--hostname",
    host,
    "--port",
    tostring(port),
    "--username",
    spec.username,
  }, spec)
  if token == "" then
    error("empty auth token")
  end

  local ssl = "sslmode=require"
  local ca = spec.ssl_ca_path and vim.fn.expand(spec.ssl_ca_path)
  if ca and vim.fn.filereadable(ca) == 1 then
    ssl = "sslmode=verify-full&sslrootcert=" .. pct_encode(ca)
  end

  return {
    -- stable id so notes/current-connection survive a reload
    id = SOURCE_NAME .. "_" .. idx .. "_" .. spec.name,
    name = spec.name,
    type = "postgres",
    url = string.format(
      "postgres://%s:%s@%s:%d/%s?%s",
      pct_encode(spec.username),
      pct_encode(token),
      host,
      port,
      pct_encode(spec.dbname),
      ssl
    ),
  }
end

-- ── dbee Source ─────────────────────────────────────────────────────────────
local last_load = 0

---@type Source
local IamSource = {}

function IamSource:name()
  return SOURCE_NAME
end

function IamSource:load()
  if vim.fn.executable("aws") ~= 1 then
    vim.notify("dbee_iam: `aws` CLI not found", vim.log.levels.ERROR)
    return {}
  end
  local conns = {}
  for i, spec in ipairs(M.connections) do
    local ok, conn = pcall(build_conn, spec, i)
    if ok then
      table.insert(conns, conn)
    else
      vim.notify(string.format("dbee_iam: '%s': %s", spec.name or i, conn), vim.log.levels.ERROR)
    end
  end
  last_load = os.time()
  return conns
end

-- ── public API ──────────────────────────────────────────────────────────────
--- Re-mint all IAM tokens (reconnects the IAM connections).
function M.refresh()
  local core = require("dbee").api.core
  -- dbee makes every newly created connection current, so a reload would
  -- otherwise silently switch to the *last* IAM connection. Restore it.
  local prev = core.is_loaded() and core.get_current_connection()
  core.source_reload(SOURCE_NAME)
  if prev and prev.id then
    pcall(core.set_current_connection, prev.id)
  end
  -- new token => re-push the connection to the language server
  require("dbee_lsp").sync()
  vim.notify("dbee_iam: tokens refreshed")
end

--- True if tokens are past their TTL (new connections would fail auth).
function M.is_stale()
  return os.time() - last_load > TOKEN_TTL
end

--- True if dbee's current connection comes from this source.
local function current_is_iam()
  if not package.loaded["dbee"] then
    return false
  end
  local core = require("dbee").api.core
  local conn = core.is_loaded() and core.get_current_connection()
  return conn and vim.startswith(conn.id or "", SOURCE_NAME .. "_") or false
end

--- Toggle dbee, re-minting tokens first if they are stale.
function M.toggle()
  local dbee = require("dbee")
  if not dbee.is_open() and M.is_stale() then
    M.refresh()
  end
  dbee.toggle()
end

--- Sources to pass to dbee.setup(); keeps dbee's default sources.
function M.sources()
  local s = require("dbee.sources")
  return {
    IamSource,
    s.EnvSource:new("DBEE_CONNECTIONS"),
    s.FileSource:new(vim.fn.stdpath("state") .. "/dbee/persistence.json"),
  }
end

function M.setup(opts)
  opts = opts or {}
  if opts.connections then
    M.connections = opts.connections
  end
  vim.api.nvim_create_user_command("DbeeIamRefresh", M.refresh, { desc = "Re-mint dbee AWS IAM tokens" })
  local cfg = opts.dbee or {}
  cfg.sources = M.sources()
  require("dbee").setup(cfg)
  require("dbee_lsp").setup()

  -- The language server opens its own pooled connections, which need a valid
  -- token too. Re-mint lazily when you start editing SQL with a stale token.
  vim.api.nvim_create_autocmd("InsertEnter", {
    group = vim.api.nvim_create_augroup("dbee-iam-lsp-refresh", { clear = true }),
    callback = function(ev)
      if vim.bo[ev.buf].filetype ~= "sql" or not M.is_stale() or not current_is_iam() then
        return
      end
      if #vim.lsp.get_clients({ bufnr = ev.buf, name = require("dbee_lsp").client_name }) == 0 then
        return
      end
      M.refresh()
    end,
  })
end

return M
