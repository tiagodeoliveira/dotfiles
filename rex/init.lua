-- Rex keys that follow the old tmux layout. The Rex defaults (cmd+d, cmd+t, ...) stay, except alt+cmd+arrow, which resizes panes here.
-- Never bind ctrl with alt: ChainYourMac owns those combinations.
-- test/check-rex-config.sh checks this file against the shortcut table of the spec.

-- alt+cmd+arrow moves pane focus by default; only ctrl+cmd+shift+arrow does here.
-- Each unbind comes before the bind of the same key: a later unbind would remove the bind.
rex.unbind("alt+cmd+left")
rex.unbind("alt+cmd+right")
rex.unbind("alt+cmd+up")
rex.unbind("alt+cmd+down")

-- direct keys
rex.bind("alt+cmd+left", "pane.resize", { direction = "left" })
rex.bind("alt+cmd+right", "pane.resize", { direction = "right" })
rex.bind("alt+cmd+up", "pane.resize", { direction = "up" })
rex.bind("alt+cmd+down", "pane.resize", { direction = "down" })
rex.bind("ctrl+shift+left", "client.tab.previous")
rex.bind("ctrl+shift+right", "client.tab.next")
rex.bind("ctrl+cmd+shift+left", "pane.focus.left")
rex.bind("ctrl+cmd+shift+right", "pane.focus.right")
rex.bind("ctrl+cmd+shift+up", "pane.focus.up")
rex.bind("ctrl+cmd+shift+down", "pane.focus.down")
-- Ghostty sent a plain newline here; Rex sends ESC[27;2;13~, which Claude Code may not read
rex.bind("shift+enter", "pane.send_key", { key = "ctrl+j" })

-- prefix ctrl+b, as in tmux
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>b", "client.navigate.back")
rex.bind("ctrl+b>ctrl+p", "client.tab.previous")
rex.bind("ctrl+b>ctrl+n", "client.tab.next")
rex.bind("ctrl+b>p", "client.tab.move.backward")
rex.bind("ctrl+b>n", "client.tab.move.forward")
rex.bind("ctrl+b>,", "client.tab.rename")
rex.bind("ctrl+b>shift+4", "session.rename")
rex.bind("ctrl+b>w", "session.switch")

-- tabs count from 1 in Rex
rex.bind("ctrl+b>1", "client.tab.goto", { index = 1 })
rex.bind("ctrl+b>2", "client.tab.goto", { index = 2 })
rex.bind("ctrl+b>3", "client.tab.goto", { index = 3 })
rex.bind("ctrl+b>4", "client.tab.goto", { index = 4 })
rex.bind("ctrl+b>5", "client.tab.goto", { index = 5 })
rex.bind("ctrl+b>6", "client.tab.goto", { index = 6 })
rex.bind("ctrl+b>7", "client.tab.goto", { index = 7 })
rex.bind("ctrl+b>8", "client.tab.goto", { index = 8 })
rex.bind("ctrl+b>9", "client.tab.goto", { index = 9 })

rex.bind("ctrl+b>z", "pane.zoom")
rex.bind("ctrl+b>x", "pane.close")
rex.bind("ctrl+b>[", "pane.copy_mode.enter")
rex.bind("ctrl+b>shift+\\", "pane.split.right")
rex.bind("ctrl+b>shift+-", "pane.split.down")
rex.bind("ctrl+b>left", "pane.focus.left")
rex.bind("ctrl+b>right", "pane.focus.right")
rex.bind("ctrl+b>up", "pane.focus.up")
rex.bind("ctrl+b>down", "pane.focus.down")

rex.bind("ctrl+b>shift+r", "client.config.reload")
rex.bind("ctrl+b>shift+p", "pane.insert_file")
