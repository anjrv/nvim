local is_nixos = vim.uv.fs_stat("/etc/NIXOS") ~= nil
if not is_nixos and vim.fn.filereadable("/etc/os-release") == 1 then
  for line in io.lines("/etc/os-release") do
    if line:match([[^ID=["']?nixos["']?$]]) then
      is_nixos = true
      break
    end
  end
end

return { is_nixos = is_nixos, use_mason = not is_nixos }
