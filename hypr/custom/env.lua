-- Prioritize local yabridge (new-wine10-embedding build) before /usr/bin
local home_dir = os.getenv("HOME")
local yabridge_dir = home_dir .. "/.local/share/yabridge"
local current_path = os.getenv("PATH") or ""
if not string.find(current_path, yabridge_dir, 1, true) then
    hl.env("PATH", yabridge_dir .. ":" .. current_path)
end

-- NVIDIA specific (optional, remove if on AMD/Intel)
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("NVD_BACKEND", "direct")
