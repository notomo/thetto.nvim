local M = {}

-- assume that cell height is twice as large as cell width
local cell_aspect_ratio = 2

local png_size = function(data)
  if data:sub(1, 8) ~= "\137PNG\r\n\26\n" or data:sub(13, 16) ~= "IHDR" then
    return nil
  end
  local w1, w2, w3, w4, h1, h2, h3, h4 = data:byte(17, 24)
  local width = ((w1 * 256 + w2) * 256 + w3) * 256 + w4
  local height = ((h1 * 256 + h2) * 256 + h3) * 256 + h4
  if width == 0 or height == 0 then
    return nil
  end
  return width, height
end

local fit = function(image_width, image_height, max_width, max_height)
  local ratio = image_width / image_height * cell_aspect_ratio
  local width = max_width
  local height = math.floor(width / ratio)
  if height > max_height then
    height = max_height
    width = math.floor(height * ratio)
  end
  return math.max(width, 1), math.max(height, 1)
end

--- @param path string
--- @param window_id integer
--- @return integer?
function M.show(path, window_id)
  local ok, data = pcall(vim.fn.readblob, path)
  if not ok or not data then
    return nil
  end

  local image_width, image_height = png_size(data)
  if not image_width then
    return nil
  end

  local config = vim.api.nvim_win_get_config(window_id)
  local border = config.border or {}
  local top_border = (border[2] and border[2] ~= "") and 1 or 0
  local left_border = (border[8] and border[8] ~= "") and 1 or 0

  local pos = vim.fn.win_screenpos(window_id)
  local max_width = vim.api.nvim_win_get_width(window_id)
  local max_height = vim.api.nvim_win_get_height(window_id)
  local width, height = fit(image_width, image_height, max_width, max_height)

  local img_ok, id = pcall(vim.ui.img.set, data, {
    row = pos[1] + top_border,
    col = pos[2] + left_border,
    width = width,
    height = height,
    zindex = config.zindex,
  })
  if not img_ok then
    return nil
  end
  return id
end

return M
