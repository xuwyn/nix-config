-- Thanks iynaix! <3
-- source: https://github.com/iynaix/dotfiles/blob/8caef9c24d4e1b0d0db9d1cc8930076912bab2f0/modules/gui/swayimg/swayimg.lua

swayimg.mode = "viewer"
swayimg.decoration = false

swayimg.text.visible = false -- hide info box
swayimg.text.timeout = 86400 -- never hide the text
swayimg.text.size = 14
swayimg.text.color = 0xffffffff
swayimg.text.background = 0x00000000

swayimg.viewer.text = {
  topleft = {
    "{path} ({frame.width}x{frame.height}) {scale} [{list.index}/{list.total}]",
  },
  topright = {},
  bottomleft = {},
}

swayimg.imagelist.fsmon = true
swayimg.imagelist.order = "numeric"
swayimg.imagelist.recursive = false
swayimg.imagelist.adjacent = true

-- fix scaling
swayimg.viewer.on_image_change(function()
  swayimg.viewer.set_fix_scale("fit")
end)

-- keyboard movement
swayimg.viewer.on_key("Left", function()
  swayimg.viewer.open("prev")
end)

swayimg.viewer.on_key("Right", function()
  swayimg.viewer.open("next")
end)

swayimg.viewer.on_key("Up", function()
  swayimg.viewer.open("prev")
end)

swayimg.viewer.on_key("Down", function()
  swayimg.viewer.open("next")
end)

swayimg.viewer.on_key("h", function()
  swayimg.viewer.open("prev")
end)

swayimg.viewer.on_key("l", function()
  swayimg.viewer.open("next")
end)

swayimg.viewer.on_key("k", function()
  swayimg.viewer.open("prev")
end)

swayimg.viewer.on_key("j", function()
  swayimg.viewer.open("next")
end)

for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  swayimg.gallery.on_key(key, function()
    swayimg.gallery.select(dir)
  end)
end

-- toggle text
swayimg.viewer.on_key("i", function()
  swayimg.text.visible = not swayimg.text.visible
end)

-- change background to be able to see black / white bars for cropping
local current_bg = 0xff000000
swayimg.viewer.on_key("n", function()
  if current_bg == 0xff000000 then
    current_bg = 0xffff00ff
  else
    current_bg = 0xff000000
  end
  swayimg.viewer.set_window_background(current_bg)
end)

-- delete image
local pending_path, pending_time

local function confirm_delete(img)
  if not img then
    return
  end

  if pending_path == img.path and os.time() - pending_time <= 3 then
    local ok, err = os.remove(img.path)
    swayimg.text.status = ok and "Deleted" or ("Delete failed: " .. err)
    pending_path = nil
  else
    pending_path, pending_time = img.path, os.time()
    swayimg.text.status = "Press x again to delete " .. img.path
  end
end

swayimg.viewer.on_key("x", function()
  confirm_delete(swayimg.viewer.get_image())
end)

swayimg.gallery.on_key("x", function()
  confirm_delete(swayimg.gallery.get_image())
end)

-- yank image
local function sh_quote(s)
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function copy_image(img)
  if img then
    os.execute("wl-copy < " .. sh_quote(img.path))
  end
end

swayimg.viewer.on_key("y", function()
  copy_image(swayimg.viewer.get_image())
end)

swayimg.gallery.on_key("y", function()
  copy_image(swayimg.gallery.get_image())
end)

-- Cropping
swayimg.viewer.on_key("w", function()
  local image = swayimg.viewer.get_image()
  if not image then
    return
  end

  local win = swayimg.get_window_size()
  local pos = swayimg.viewer.get_position()
  local scale = swayimg.viewer.scale

  -- visible area, converted to original image pixels
  local x = math.floor(math.max(0, -pos.x) / scale)
  local y = math.floor(math.max(0, -pos.y) / scale)
  local w = math.ceil((win.width - pos.x) / scale) - x
  local h = math.ceil((win.height - pos.y) / scale) - y

  local out = image.path:gsub("%.[^./]+$", "") .. "-cropped-" .. os.time() .. ".png"
  local geometry = string.format("%dx%d+%d+%d", w, h, x, y)

  os.execute(
    "magick " .. sh_quote(image.path) .. " -auto-orient -crop " .. geometry .. " +repage " .. sh_quote(out) .. " &"
  )
  swayimg.text.status = "Cropped " .. geometry
end)

-- Slide show toggle
swayimg.slideshow.timeout = 3

local function toggle_slideshow()
  if swayimg.mode == "slideshow" then
    swayimg.imagelist.order = "numeric"
    swayimg.mode = "viewer"
  else
    swayimg.imagelist.order = "random"
    swayimg.mode = "slideshow"
  end
end

swayimg.viewer.on_key("s", toggle_slideshow)
swayimg.gallery.on_key("s", toggle_slideshow)
swayimg.slideshow.on_key("s", toggle_slideshow)
