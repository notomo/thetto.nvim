local ntf = require("ntf")
local describe, it, before_each, after_each = ntf.describe, ntf.it, ntf.before_each, ntf.after_each
local helper = require("thetto.test.helper")
local thetto = require("thetto")
local assert = helper.typed_assert(ntf.assert)

describe("file/mru store", function()
  local store_file_path
  before_each(function()
    helper.before_each()
    helper.test_data = require("thetto.vendor.misclib.test.data_dir").setup(vim.fs.joinpath(helper.root, "spec"))
    helper.test_data:cd("")
    store_file_path = helper.test_data:create_file("store.txt")
  end)

  after_each(function()
    helper.test_data:teardown()
    helper.after_each()
  end)

  it("can store mru file paths", function()
    local file_path1 = helper.test_data:create_file("file1")
    local file_path2 = helper.test_data:create_file("file2")

    thetto.setup_store("file/mru", {
      file_path = store_file_path,
      save_events = { "TabNew" },
    })
    vim.cmd.edit("file1")
    vim.cmd.edit("file2")
    vim.cmd.tabedit()

    local f = io.open(store_file_path)
    assert(f)
    local content = vim.fn.split(f:read("*a"), "\n", false)
    f:close()
    local want = {
      file_path1,
      file_path2,
    }
    assert.same(want, content)
  end)

  it("stores original file path for thetto-git buffer", function()
    local file_path = helper.test_data:create_file("file")

    thetto.setup_store("file/mru", {
      file_path = store_file_path,
      save_events = { "TabNew" },
    })

    local bufnr = vim.api.nvim_create_buf(false, true)
    vim.b[bufnr].thetto_git_state = {
      path = file_path,
      revision = "HEAD",
    }
    vim.api.nvim_buf_set_name(bufnr, "thetto-git://" .. file_path)
    vim.api.nvim_win_set_buf(0, bufnr)
    vim.cmd.tabedit()

    local f = io.open(store_file_path)
    assert(f)
    local content = vim.fn.split(f:read("*a"), "\n", false)
    f:close()
    local want = {
      file_path,
    }
    assert.same(want, content)
  end)
end)
