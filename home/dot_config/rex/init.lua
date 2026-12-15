-- Migrated from ~/.tmux.conf (prefix ctrl+w)

rex.bind("ctrl+w>ctrl+w", "pane.send_key", { key = "ctrl+w" })
rex.bind("ctrl+w>shift+\\", "pane.split", { direction = "right" })
-- Clavier AZERTY Mac : | = option+shift+L
rex.bind("ctrl+w>alt+shift+l", "pane.split", { direction = "right" })
rex.bind("ctrl+w>-", "pane.split", { direction = "down" })
rex.bind("ctrl+w>r", "client.config.reload")
rex.bind("ctrl+w>s", "session.switch")

-- Resize / zoom (tmux bind -r): plain sequences
rex.bind("ctrl+w>j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("ctrl+w>k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("ctrl+w>l", "pane.resize", { amount = 5, direction = "right" })
rex.bind("ctrl+w>h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("ctrl+w>m", "pane.zoom")

-- Repeat mode: ctrl+w then ctrl+r enters, enter or escape leaves
rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+w>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("repeat/j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("repeat/k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("repeat/l", "pane.resize", { amount = 5, direction = "right" })
rex.bind("repeat/h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("repeat/m", "pane.zoom")

-- Sessionizer (équivalent de ~/.local/bin/tmux-sessionizer.sh)
-- Choisit un dossier, crée (ou réutilise) une session nommée d'après lui, puis y bascule.
local sessionizer_roots = { "~", "~/Dev", "~/Documents", "~/Projets", "~/.config" }

rex.action{
  name  = "sessionizer",
  title = "Sessionizer: ouvrir un projet…",
  keywords = "project projet tmux fzf dossier",
  args  = { dir = "string?" },
  run   = function(ctx, args)
    local home = os.getenv("HOME")
    local dir = args.dir
    if dir == nil or dir == "" then
      local cmd = { "find" }
      for _, r in ipairs(sessionizer_roots) do
        local p = r:gsub("^~", home)
        table.insert(cmd, p)
      end
      for _, a in ipairs({ "-mindepth", "1", "-maxdepth", "1", "-type", "d" }) do
        table.insert(cmd, a)
      end
      local r = rex.exec(cmd, { timeout = 10 })
      local items, seen = {}, {}
      for line in (r and r.stdout or ""):gmatch("[^\n]+") do
        if not seen[line] then
          seen[line] = true
          table.insert(items, { id = line, title = (line:gsub("^" .. home:gsub("%p", "%%%0"), "~")) })
        end
      end
      table.sort(items, function(a, b) return a.title < b.title end)
      dir = rex.ui.pick{ title = "Ouvrir un projet", placeholder = "Filtrer les dossiers…", items = items }
      if dir == nil then return end
    end
    dir = dir:gsub("^~", home):gsub("/+$", "")

    local name = (dir:match("([^/]+)$") or dir):gsub("%.", "_")

    local session_id
    local list = rex.call("session.list")
    for _, s in ipairs((list and list.sessions) or {}) do
      if s.label == name then session_id = s.session_id break end
    end

    if session_id == nil then
      local created, err = rex.call("session.create", {
        label = name,
        initial_windows = { {
          layout = rex.layout.block{
            flavor  = "com.superlogical.terminal.shell",
            options = { cwd = dir },
          },
        } },
      })
      if created == nil then error("session.create: " .. tostring(err), 0) end
      session_id = created.session_id
    end

    if ctx.client_id then
      rex.client.queue("session.select", { session_id = session_id })
    end
    return { session_id = session_id, label = name, dir = dir }
  end,
}

rex.bind("ctrl+w>f", "sessionizer")

-- Navigation entre panes : ctrl+w puis flèche (comme tmux)
rex.bind("ctrl+w>left",  "pane.focus", { direction = "left" })
rex.bind("ctrl+w>right", "pane.focus", { direction = "right" })
rex.bind("ctrl+w>up",    "pane.focus", { direction = "up" })
rex.bind("ctrl+w>down",  "pane.focus", { direction = "down" })
