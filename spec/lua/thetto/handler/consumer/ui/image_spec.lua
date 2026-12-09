local ntf = require("ntf")
local describe, it, before_each, after_each = ntf.describe, ntf.it, ntf.before_each, ntf.after_each
local helper = require("thetto.test.helper")
local thetto = require("thetto")
local assert = helper.typed_assert(ntf.assert)

local write_png = function(width, height)
  local u32 = function(n)
    return string.char(
      bit.band(bit.rshift(n, 24), 0xFF),
      bit.band(bit.rshift(n, 16), 0xFF),
      bit.band(bit.rshift(n, 8), 0xFF),
      bit.band(n, 0xFF)
    )
  end
  local data = "\137PNG\r\n\26\n" .. u32(13) .. "IHDR" .. u32(width) .. u32(height) .. "\8\2\0\0\0"
  local path = vim.fn.tempname() .. ".png"
  local f = io.open(path, "wb") --[[@as file*]]
  f:write(data)
  f:close()
  return path
end

describe("image preview", function()
  local original_img = vim.ui.img
  local shown
  local deleted

  before_each(function()
    helper.before_each()
    shown = {}
    deleted = {}
    vim.ui.img = {
      set = function(_, opts)
        table.insert(shown, opts)
        return #shown
      end,
      del = function(id)
        table.insert(deleted, id)
        return true
      end,
      get = function() end,
    }
  end)

  after_each(function()
    vim.ui.img = original_img
    helper.after_each()
  end)

  it("shows png file in sidecar", function()
    local path = write_png(40, 20)
    local p = thetto.start({
      collect = function()
        return {
          { value = "image", path = path },
        }
      end,
      kind_name = "file",
    })
    helper.wait(p)

    assert.equal(1, #shown)

    local opts = shown[1]
    helper.go_to_sidecar(" " .. vim.fs.basename(path) .. " ")
    local width = vim.api.nvim_win_get_width(0)
    local height = vim.api.nvim_win_get_height(0)
    assert.is_true(opts.width <= width)
    assert.is_true(opts.height <= height)
  end)

  it("deletes image on quit", function()
    local path = write_png(10, 10)
    local p = thetto.start({
      collect = function()
        return {
          { value = "image", path = path },
        }
      end,
      kind_name = "file",
    })
    helper.wait(p)

    thetto.quit()

    assert.same({ 1 }, deleted)
  end)

  it("deletes image when previewing another item", function()
    local path = write_png(10, 10)
    local p = thetto.start({
      collect = function()
        return {
          { value = "image", path = path },
          { value = "text", path = helper.root .. "/README.md" },
        }
      end,
      kind_name = "file",
    })
    helper.wait(p)

    thetto.call_consumer("move_to_list")
    vim.cmd.normal({ args = { "j" }, bang = true })
    vim.api.nvim_exec_autocmds("CursorMoved", { buffer = 0 })
    vim.wait(1000, function()
      return #deleted > 0
    end, 10)

    assert.same({ 1 }, deleted)
    assert.equal(1, #shown)
  end)
end)
