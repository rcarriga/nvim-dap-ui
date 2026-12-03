local api = vim.api
local windows = require("dapui.windows")

describe("checking window resize handling", function()
  local layout
  local win_configs = {
    { id = "a", size = 0.6 },
    { id = "b", size = 0.2 },
    { id = "c", size = 0.2 },
  }
  local buffers
  local external_win

  before_each(function()
    buffers = {}
    for index, win_conf in ipairs(win_configs) do
      local buf = api.nvim_create_buf(true, true)
      api.nvim_buf_set_name(buf, win_conf.id)
      buffers[index] = function()
        return buf
      end
    end

    external_win = api.nvim_get_current_win()
    layout = windows.area_layout(10, "right", win_configs, buffers)
    layout:open()
    api.nvim_set_current_win(external_win)
    windows.layouts[#windows.layouts + 1] = layout
  end)

  after_each(function()
    for i, _ in ipairs(windows.layouts) do
      if windows.layouts[i] == layout then
        table.remove(windows.layouts, i)
        break
      end
    end
    for _, get_buf in ipairs(buffers) do
      vim.api.nvim_buf_delete(get_buf(), { force = true })
    end
    layout:close()
  end)

  it("does nothing when no dap-ui windows were resized", function()
    local width = api.nvim_win_get_width(layout.opened_wins[1])
    windows._on_win_resized({ external_win })
    assert.equal(width, api.nvim_win_get_width(layout.opened_wins[1]))
  end)

  it("restores sizes when a dap-ui window is resized indirectly", function()
    api.nvim_win_set_width(layout.opened_wins[1], 5)
    local changed = {}
    for _, win in ipairs(layout.opened_wins) do
      changed[#changed + 1] = win
    end
    windows._on_win_resized(changed)
    assert.equal(10, api.nvim_win_get_width(layout.opened_wins[1]))
  end)

  it("records new sizes when a dap-ui window is resized directly", function()
    api.nvim_set_current_win(layout.opened_wins[1])
    api.nvim_win_set_width(layout.opened_wins[1], 12)
    windows._on_win_resized({ layout.opened_wins[1] })
    assert.equal(12, layout.area_state.size)
    api.nvim_set_current_win(external_win)
  end)

  it("restore is idempotent on repeat events", function()
    local changed = {}
    for _, win in ipairs(layout.opened_wins) do
      changed[#changed + 1] = win
    end
    windows._on_win_resized(changed)
    windows._on_win_resized(changed)
    assert.equal(10, api.nvim_win_get_width(layout.opened_wins[1]))
    api.nvim_win_set_width(layout.opened_wins[1], 5)
    windows._on_win_resized(changed)
    windows._on_win_resized(changed)
    assert.equal(10, api.nvim_win_get_width(layout.opened_wins[1]))
  end)
end)
