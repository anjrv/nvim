-- Bridge nvim-dbee -> postgres-language-server (lspconfig: postgres_lsp).
--
-- pgls needs a live DB connection for schema-aware completion/hover/typecheck.
-- Rather than duplicating credentials in a postgres-language-server.jsonc, we
-- push dbee's *current* connection to the running server with the
-- `pgls/set_configuration_overrides` request (pgls >= 0.26). This follows
-- connection switches in the drawer and IAM token refreshes (see dbee_iam).
local M = {}

M.client_name = "postgres_lsp"

local POSTGRES_TYPES = { postgres = true, postgresql = true, pg = true }

-- Database selections belong to a connection and survive IAM URL refreshes.
local selected_databases = {}

---@type table|nil
local current = nil

local function dbee_ready()
  return package.loaded["dbee"] ~= nil and require("dbee").api.core.is_loaded()
end

-- dbee hands back the *unexpanded* params; expand the common env template.
local function expand(url)
  return (url:gsub('{{%s*env%s+"([^"]+)"%s*}}', function(var)
    return os.getenv(var) or ""
  end))
end

-- Swap the database segment of a postgres URL (for :database_selected).
local function with_database(url, db)
  local pre, rest = url:match("^(%a[%w+.-]*://[^/?#]*)(.*)$")
  if not pre then
    return url
  end
  local query = rest:match("(%?.*)$") or ""
  return pre .. "/" .. vim.uri_encode(db, "rfc2396") .. query
end

---@param conn ConnectionParams|nil
---@param database string|nil
---@return table overrides
local function overrides_for(conn, database)
  if not conn or not POSTGRES_TYPES[(conn.type or ""):lower()] or not conn.url then
    -- not a postgres connection: keep syntax/lint features, skip the DB
    return { db = { disableConnection = true } }
  end
  local url = expand(conn.url)
  if database then
    url = with_database(url, database)
  end
  return { db = { connectionString = url } }
end

local function fallback_root()
  return vim.fn.stdpath("state") .. "/dbee"
end

-- Only the shared dbee workspace is driven by dbee; projects with their own
-- postgres-language-server.jsonc keep their configured connection.
local function clients()
  return vim.tbl_filter(function(c)
    return c.root_dir == fallback_root()
  end, vim.lsp.get_clients({ name = M.client_name }))
end

local function push(client)
  if not current then
    return
  end
  client:request("pgls/set_configuration_overrides", { overrides = current }, function(err)
    if err then
      vim.notify("dbee_lsp: failed to apply connection: " .. (err.message or vim.inspect(err)), vim.log.levels.WARN)
    end
  end)
end

--- Re-read dbee's current connection and push it to every pgls client.
function M.sync()
  if not dbee_ready() then
    return
  end
  local conn = require("dbee").api.core.get_current_connection()
  current = overrides_for(conn, conn and selected_databases[conn.id])
  for _, client in ipairs(clients()) do
    push(client)
  end
end

--- Call once after dbee.setup().
function M.setup()
  local core = require("dbee").api.core
  core.register_event_listener("current_connection_changed", function()
    M.sync()
  end)
  core.register_event_listener("database_selected", function(data)
    if data and data.conn_id then
      selected_databases[data.conn_id] = data.database_name
      M.sync()
    end
  end)

  -- dbee may have been loaded after pgls already attached to a buffer
  M.sync()
end

-- Clients that start after dbee picked a connection get the current state.
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("dbee-lsp-attach", { clear = true }),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if not client or client.name ~= M.client_name or client.root_dir ~= fallback_root() then
      return
    end
    if dbee_ready() then
      M.sync()
    else
      -- dbee not loaded yet: keep pgls off its default target
      -- (127.0.0.1:5432 postgres/postgres), which may be an unrelated local DB.
      -- Opening dbee will push the real connection.
      current = { db = { disableConnection = true } }
      push(client)
    end
  end,
})

--- lspconfig root_dir: honour a project's postgres-language-server.jsonc,
--- otherwise share one workspace (driven by dbee) for notes/scratch sql files.
function M.root_dir(bufnr, on_dir)
  local root = vim.fs.root(bufnr, { "postgres-language-server.jsonc" })
  if not root then
    root = fallback_root()
    vim.fn.mkdir(root, "p")
  end
  on_dir(root)
end

return M
